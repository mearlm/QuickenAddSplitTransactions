property scriptVersion : "__GIT_VERSION__"

-- 1. FILE PICKER & INITIAL PATH SETTING
try
	set downloadsPath to (path to downloads folder)
	set chosenFile to choose file with prompt "Select your Quicken CSV Instruction File:" default location downloadsPath of type {"csv", "txt"}
	set csvFilePath to POSIX path of chosenFile
on error
	return -- User clicked cancel, exit gracefully
end try

-- Read the file content directly into AppleScript memory
set fileText to read chosenFile as «class utf8»
set textLines to paragraphs of fileText
set csvRows to {}

-- Pure AppleScript CSV parsing utility loop
set sourceLineNum to 0
set headerSeen to false

repeat with aLine in textLines
	set sourceLineNum to sourceLineNum + 1
	set cleanLine to my trimText(aLine)
	if (length of cleanLine > 0) and (character 1 of cleanLine is not "#") then
		try
			set rowItems to my parseCSVLine(cleanLine)
		on error errMsg
			display dialog "🛑 CSV Parse Error:" & return & return & errMsg
			return
		end try
		if (count of rowItems) > 0 then
			set firstField to item 1 of rowItems
			
			-- Ignore rows that were exported by Excel as ",,,"
			if firstField is not "" then
				if not headerSeen and (count of csvRows) is 0 and rowItems is {"Command", "Date", "Payee", "Category", "Amount", "Memo", "Transfer"} then
					set headerSeen to true
				else
					copy rowItems to end of csvRows
				end if
			end if
		end if
	end if
end repeat


-- 2. PREFLIGHT VALIDATION ENGINE (Protects Quicken from bad data)
set totalRows to count of csvRows
if totalRows is equal to 0 then
	display dialog "🛑 Validation Error: The file contains 0 valid instructions." buttons {"OK"} default button 1
	return
end if

set txCount to 0
set ordinaryTxCount to 0
set splitTxCount to 0
set totalSplitCount to 0
set directTxCount to 0
set sourcePositiveCents to 0
set sourceNegativeCents to 0
set previewRows to {}
set isInsideTx to false
set expectedTotal to 0
set runningSplitSum to 0
set currentTxDate to ""
set currentTxPayee to ""

repeat with i from 1 to totalRows
	set currentRow to item i of csvRows
	set cmd to item 1 of currentRow
	
	if cmd is "NewTransaction" then
		
		set fieldCount to count of currentRow
		if fieldCount is not 5 and fieldCount is not 7 then
			display dialog "🛑 Invalid NewTransaction row " & i & ¬
				": expected 5 or 7 fields, found " & fieldCount & "."
			return
		end if
		
		if isInsideTx then
			display dialog "🛑 Preflight Validation Failed!" & return & return & ¬
				"Transaction #" & txCount & " (" & currentTxDate & ¬
				" - " & currentTxPayee & ¬
				") is missing a closing 'SaveTransaction' instruction row."
			return
		end if
		
		set txCount to txCount + 1
		if fieldCount is 5 then
			set isInsideTx to true
			set amountField to 4
		else
			set ordinaryTxCount to ordinaryTxCount + 1
			set amountField to 5
		end if
		
		set currentTxDate to item 2 of currentRow
		set currentTxPayee to item 3 of currentRow
		try
			set expectedTotal to my amountInCents(item amountField of currentRow)
		on error errMsg
			display dialog "Invalid transaction amount at instruction row " & i & ": " & errMsg
			return
		end try
		if expectedTotal > 0 then
			set sourcePositiveCents to sourcePositiveCents + expectedTotal
		else
			set sourceNegativeCents to sourceNegativeCents + expectedTotal
		end if
		if (count of previewRows) < 3 then copy {currentTxPayee, expectedTotal} to end of previewRows
		
		set splitCount to 0
		set runningSplitSum to 0
		
	else if cmd is "Split" then
		
		if (count of currentRow) is not 5 then
			display dialog "🛑 Invalid Split row " & i & ¬
				": expected 5 fields, found " & (count of currentRow) & "."
			return
		end if
		
		if not isInsideTx then
			display dialog "🛑 Preflight Validation Failed!" & return & return & ¬
				"Found an orphan 'Split' command at row " & i & ¬
				" with no active split transaction open."
			return
		end if
		
		set splitCount to splitCount + 1
		set totalSplitCount to totalSplitCount + 1
		
		-- Fixed positions in v2
		set splitAmtStr to item 3 of currentRow
		
		try
			set runningSplitSum to runningSplitSum + (my amountInCents(splitAmtStr))
		on error errMsg
			display dialog "Invalid split amount at instruction row " & i & ": " & errMsg
			return
		end try
		
	else if cmd is "SaveTransaction" then
		if not isInsideTx then
			display dialog "🛑 Preflight Validation Failed!" & return & return & "Found an orphan 'SaveTransaction' command at row " & i & " with no active transaction open." buttons {"OK"} default button 1
			return
		end if
		if splitCount is equal to 0 then
			display dialog "🛑 Preflight Validation Failed!" & return & return & ¬
				"Transaction #" & txCount & " (" & currentTxDate & " - " & currentTxPayee & ¬
				") contains no Split instructions." buttons {"OK"} default button 1
			return
		end if
		if (count of currentRow) is not 5 then
			display dialog "🛑 Invalid SaveTransaction row " & i & ": expected 5 fields."
			return
		end if
		if (item 2 of currentRow) is not "" or ¬
			(item 3 of currentRow) is not "" or ¬
			(item 4 of currentRow) is not "" or ¬
			(item 5 of currentRow) is not "" then
			
			display dialog "🛑 Invalid SaveTransaction row " & i & ": unexpected data in trailing fields."
			return
		end if
		
		-- Exact comparison in integer cents.
		if runningSplitSum is not equal to expectedTotal then
			set splitTotalStr to my formatCents(runningSplitSum)
			set expectedTotalStr to my formatCents(expectedTotal)
			
			display dialog "🛑 Preflight Validation Failed!" & return & return & "Stopped before Transaction " & txCount & " (" & currentTxDate & " - " & currentTxPayee & "):" & return & "Split total " & splitTotalStr & " does not equal expected transaction total " & expectedTotalStr & "." buttons {"OK"} default button 1
			return
		end if
		
		-- Quicken collapses single-split transactions
		-- into ordinary register transactions.
		if splitCount is 1 then
			set ordinaryTxCount to ordinaryTxCount + 1
		else
			set splitTxCount to splitTxCount + 1
		end if
		set isInsideTx to false
	else
		display dialog "🛑 Preflight Validation Failed!" & return & return & "Unknown command identifier structure found: '" & cmd & "' at instruction line " & i & "." buttons {"OK"} default button 1
		return
	end if
end repeat

-- Check if file ended abruptly without a save command
if isInsideTx then
	display dialog "🛑 Preflight Validation Failed!" & return & return & "The file ended abruptly. The last Transaction #" & txCount & " (" & currentTxDate & ") is missing its closing 'SaveTransaction' instruction." buttons {"OK"} default button 1
	return
end if


-- Confirm the validated import and select the sign convention before touching Quicken.
set reverseSigns to true
repeat
	if reverseSigns then
		set importButton to "🔴 Import Reversed"
	else
		set importButton to "🟢 Import Preserved"
	end if
	set previewText to my importPreview(txCount, ordinaryTxCount, splitTxCount, totalSplitCount, sourcePositiveCents, sourceNegativeCents, previewRows, reverseSigns)
	try
	    set selectedButton to button returned of (display dialog previewText with title "QAST - Import Confirmation" buttons {"Cancel", "Flip Signs", importButton} default button importButton cancel button "Cancel")
	on error number -128
		return -- No Quicken interaction or archiving on cancellation.
	end try
	if selectedButton is importButton then exit repeat

	set reverseSigns to not reverseSigns
end repeat
set uploadStartTime to current date

-- 3. INTERFACE AUTOMATION EXECUTION (Only runs if data passes 100%)
tell application "Quicken" to activate
delay 1.0

repeat with targetRow in csvRows
	set commandType to item 1 of targetRow
	
	if commandType is "NewTransaction" then
		
		if (count of targetRow) is 7 then
			set txDate to item 2 of targetRow
			set txPayee to item 3 of targetRow
			set txCategory to item 4 of targetRow
			set txAmount to item 5 of targetRow
			set txMemo to item 6 of targetRow
			set txTransfer to item 7 of targetRow
			set directTxCount to directTxCount + 1
			tell application "System Events"
				tell process "Quicken"
					keystroke "n" using {command down}
					delay 0.3
					keystroke txDate
					keystroke tab
					delay 0.2
					keystroke txPayee
					-- Clear any payee suggested by Quicken automatch.
					key code 117
					keystroke tab
					delay 0.2
					-- Clear any category suggested by Quicken for this payee.
					keystroke "a" using {command down}
					key code 51
					if txCategory is not "" then
						keystroke txCategory
						-- Clear any category autocompletion suggested by Quicken automatch.
						key code 117
					end if
					keystroke tab
					delay 0.2
					keystroke (my selectedAmount(txAmount, reverseSigns))
					keystroke tab
					delay 0.2
					keystroke txMemo
					keystroke tab
					delay 0.2
					if txTransfer is not "" then keystroke txTransfer
					delay 0.2
					keystroke return
				end tell
			end tell
			delay 0.6
		else
			set txDate to item 2 of targetRow
			set txPayee to item 3 of targetRow
			set txAmount to item 4 of targetRow
			set txMemo to item 5 of targetRow
		
			set isFirstSplit to true
		
			tell application "System Events"
				tell process "Quicken"
					keystroke "n" using {command down}
					delay 0.3
					keystroke txDate
					keystroke tab
					delay 0.2
					keystroke txPayee
					-- Clear any payee suggested by Quicken automatch.
					key code 117
					keystroke tab
					delay 0.2
					keystroke tab
					delay 0.2
					keystroke (my selectedAmount(txAmount, reverseSigns))
					keystroke tab
					delay 0.2
					keystroke txMemo
					delay 0.2
					keystroke "s" using {command down, option down}
					delay 0.8
					-- Navigate past the register Transfer field
					keystroke tab
					delay 0.2
					-- Enter the first split Category field
					keystroke tab
					delay 0.2
				end tell
			end tell
		end if
		

	else if commandType is "Split" then
		
		set splitCategory to item 2 of targetRow
		set splitAmount to item 3 of targetRow
		set splitMemo to item 4 of targetRow
		set splitTransfer to item 5 of targetRow
		
		tell application "System Events"
			tell process "Quicken"
				if not isFirstSplit then
					keystroke "n" using {command down, shift down}
					delay 0.4
				end if
				keystroke splitCategory
				-- Clear any category autocompletion suggested by Quicken automatch.
				key code 117
				keystroke tab
				delay 0.2
				keystroke tab
				delay 0.2
				if splitTransfer is not "" then
					keystroke splitTransfer
					delay 0.1
				end if
				keystroke tab
				delay 0.2
				keystroke (my selectedAmount(splitAmount, reverseSigns))
				keystroke tab
				delay 0.2
				keystroke splitMemo
				delay 0.2
			end tell
		end tell
		set isFirstSplit to false
		
	else if commandType is "SaveTransaction" then
		tell application "System Events"
			tell process "Quicken"
				keystroke return
			end tell
		end tell
		-- Bypasses the application timeout by waiting safely in the OS container layer 
		-- to allow the balanced row UI window to close and commit entirely.
		delay 0.6
	end if
end repeat
set uploadElapsedSeconds to (current date) - uploadStartTime


-- 4. AUTOMATED ARCHIVE CLEANUP (Fires only on successful data processing)
set archiveStatus to "Instruction file archived successfully."
try
	set curDate to (current date)
	set ymd to (year of curDate as text) & "-" & text -2 thru -1 of ("0" & (month of curDate as integer)) & "-" & text -2 thru -1 of ("0" & day of curDate)
	set hms to text -2 thru -1 of ("0" & hours of curDate) & text -2 thru -1 of ("0" & minutes of curDate) & text -2 thru -1 of ("0" & seconds of curDate)
	set timestamp to ymd & "_" & hms
	
	set archiveFolderPath to (POSIX path of downloadsPath) & "Quicken_Archive/"
	do shell script "mkdir -p " & quoted form of archiveFolderPath
	
	tell application "System Events"
		set oldName to name of chosenFile
		set ext to name extension of chosenFile
		set baseName to text 1 thru -((length of ext) + 2) of oldName
		set newName to baseName & "_" & timestamp & "." & ext
	end tell
	
	set destinationPath to archiveFolderPath & newName
	do shell script "mv " & quoted form of csvFilePath & " " & quoted form of destinationPath
on error errMsg
	set archiveStatus to "⚠️ Warning: transaction entry succeeded, but archiving failed: " & errMsg
end try


-- 5. SUCCESS NOTIFICATION
set entryCount to directTxCount + totalSplitCount
set secondsPerEntry to (round (uploadElapsedSeconds * 100 / entryCount)) / 100
display dialog "✅ Data entry automation sequence completed successfully!" & return & return & "Processed " & txCount & " transactions cleanly into your register. " & return & "Upload time: " & uploadElapsedSeconds & " seconds." & return & "Average time per entry: " & secondsPerEntry & " seconds." & return & archiveStatus buttons {"Finished"} default button 1


---------------------------------------------------------------------
-- HELPER UTILITIES: Numerical Extraction & Text Logic
---------------------------------------------------------------------
on amountInCents(valStr)
	-- Validate US currency notation before removing formatting.
	set rawAmount to my stripLeadingTrailingSpace(valStr as text)
	if rawAmount contains return or rawAmount contains linefeed then error "Invalid currency amount: " & valStr
	set negativeAmount to false
	if rawAmount starts with "(" and rawAmount ends with ")" then
		set negativeAmount to true
		if length of rawAmount < 3 then error "Empty accounting amount."
		set rawAmount to text 2 thru -2 of rawAmount
	else if rawAmount starts with "-" or rawAmount starts with "+" then
		set negativeAmount to rawAmount starts with "-"
		if length of rawAmount < 2 then error "Missing amount after sign."
		set rawAmount to text 2 thru -1 of rawAmount
	end if
	if rawAmount starts with "$" then
		if length of rawAmount < 2 then error "Missing amount after currency symbol."
		set rawAmount to text 2 thru -1 of rawAmount
	end if
	-- Accept ungrouped digits or correctly grouped thousands, with up to two decimals.
	set amountPattern to "^([0-9]+|[0-9]{1,3}(,[0-9]{3})+)([.][0-9]{1,2})?$|^[.][0-9]{1,2}$"
	try
		do shell script "/usr/bin/printf '%s' " & quoted form of rawAmount & " | /usr/bin/grep -Eq " & quoted form of amountPattern
	on error
		error "Invalid currency amount: " & valStr
	end try
	set wholeCents to 0
	set fractionalDigits to 0
	set afterDecimal to false
	repeat with ch in characters of rawAmount
		set c to contents of ch
		if c is "." then
			set afterDecimal to true
		else if c is not "," then
			set wholeCents to wholeCents * 10 + (c as integer)
			if afterDecimal then set fractionalDigits to fractionalDigits + 1
		end if
	end repeat
	repeat while fractionalDigits < 2
		set wholeCents to wholeCents * 10
		set fractionalDigits to fractionalDigits + 1
	end repeat
	if negativeAmount then return -wholeCents
	return wholeCents
end amountInCents

on formatQuickenAmount(valStr)
	return my formatCents(my amountInCents(valStr))
end formatQuickenAmount

on formatCents(centsValue)
	set signText to "+"
	if centsValue < 0 then
		set signText to "-"
		set centsValue to -centsValue
	end if
	set dollarText to (centsValue div 100) as text
	set centText to (centsValue mod 100) as text
	if length of centText = 1 then set centText to "0" & centText
	return signText & dollarText & "." & centText
end formatCents

on explicitlySignAmount(amountText)
	return my formatQuickenAmount(amountText)
end explicitlySignAmount

on explicitlySignReversedAmount(amountText)
	return my formatCents(-(my amountInCents(amountText)))
end explicitlySignReversedAmount

on selectedAmount(amountText, reverseSigns)
	if reverseSigns then return my explicitlySignReversedAmount(amountText)
	return my explicitlySignAmount(amountText)
end selectedAmount

on importPreview(txCount, ordinaryTxCount, splitTxCount, totalSplitCount, sourcePositiveCents, sourceNegativeCents, previewRows, reverseSigns)
	if reverseSigns then
		set modeText to "🔴 REVERSE SOURCE SIGNS"
		set depositCents to -sourceNegativeCents
		set withdrawalCents to -sourcePositiveCents
	else
		set modeText to "🟢 PRESERVE SOURCE SIGNS"
		set depositCents to sourcePositiveCents
		set withdrawalCents to sourceNegativeCents
	end if
	set previewText to "Preflight validation successful." & return & "Transactions: " & txCount & return & "Ordinary: " & ordinaryTxCount & " | Split transactions: " & splitTxCount & return & "Split instructions: " & totalSplitCount & return & return
	set previewText to previewText & "Sign convention: " & modeText & return & return
	set previewText to previewText & "Source positive: " & my formatCents(sourcePositiveCents) & return & "Source negative: " & my formatCents(sourceNegativeCents) & return & "Source net: " & my formatCents(sourcePositiveCents + sourceNegativeCents) & return & return
	set previewText to previewText & "Quicken inflows: " & my formatCents(depositCents) & return & "Quicken outflows: " & my formatCents(withdrawalCents) & return & "Quicken net: " & my formatCents(depositCents + withdrawalCents) & return & return
	set previewText to previewText & "First transactions (source to Quicken):" & return
	repeat with sampleRow in previewRows
		set samplePayee to item 1 of sampleRow
		if length of samplePayee > 35 then set samplePayee to (text 1 thru 32 of samplePayee) & "..."
		set sampleCents to item 2 of sampleRow
		set targetCents to sampleCents
		if reverseSigns then set targetCents to -sampleCents
		set previewText to previewText & samplePayee & ": " & my formatCents(sampleCents) & " -> " & my formatCents(targetCents) & return
	end repeat
	return previewText & return & "Select the Import account in Quicken. Verify register order: Date, Payee, Category, Amount, Memo, Transfer."
end importPreview

on trimText(txt)
	set d to AppleScript's text item delimiters
	set AppleScript's text item delimiters to {space, tab, return, character id 10, character id 13}
	set textItems to text items of txt
	set cleanItems to {}
	repeat with itemPtr in textItems
		if length of itemPtr > 0 then copy contents of itemPtr to end of cleanItems
	end repeat
	set AppleScript's text item delimiters to space
	set combinedText to cleanItems as string
	set AppleScript's text item delimiters to d
	return combinedText
end trimText

on parseCSVLine(csvLine)
	set parsedFields to {}
	set currentField to ""
	set insideQuotes to false
	repeat with i from 1 to count of csvLine
		set char to character i of csvLine
		if char is "\"" then
			set insideQuotes to not insideQuotes
		else if char is "," and not insideQuotes then
			copy my stripLeadingTrailingSpace(currentField) to end of parsedFields
			set currentField to ""
		else
			set currentField to currentField & char
		end if
	end repeat
	if insideQuotes then
		error "Unmatched double-quote in CSV line: " & csvLine
	end if
	copy my stripLeadingTrailingSpace(currentField) to end of parsedFields
	return parsedFields
end parseCSVLine

on stripLeadingTrailingSpace(txt)
	if txt is "" then return ""
	repeat while txt starts with " " or txt starts with tab
		if length of txt > 1 then set txt to text 2 thru -1 of txt
		if length of txt ≤ 1 and (txt starts with " " or txt starts with tab) then return ""
	end repeat
	repeat while txt ends with " " or txt ends with tab
		if length of txt > 1 then set txt to text 1 thru -2 of txt
		if length of txt ≤ 1 and (txt ends with " " or txt ends with tab) then return ""
	end repeat
	return txt
end stripLeadingTrailingSpace
