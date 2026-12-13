set cases to {{"8.79", "+8.79"}, {"+8.79", "+8.79"}, {"-8.79", "-8.79"}, {"(8.79)", "-8.79"}, {"$1,234.56", "+1234.56"}, {"($1,234.56)", "-1234.56"}, {"100", "+100.00"}, {"0", "+0.00"}, {".5", "+0.50"}}
repeat with testCase in cases
	set actual to my formatQuickenAmount(item 1 of testCase)
	if actual is not item 2 of testCase then error "Unexpected result: " & actual
end repeat
repeat with badValue in {"", "abc", "1,23", "1.234", "--1", "(1", "1-2"}
	set rejected to false
	try
		my formatQuickenAmount(contents of badValue)
	on error
		set rejected to true
	end try
	if not rejected then error "Accepted invalid amount: " & badValue
end repeat
set reverseCases to {{"1002.20", "-1002.20"}, {"(1.21)", "+1.21"}, {"-0.00", "+0.00"}, {"$244.62", "-244.62"}}
repeat with testCase in reverseCases
	if my explicitlySignReversedAmount(item 1 of testCase) is not item 2 of testCase then error "Reverse sign test failed."
end repeat
if (my amountInCents("244.62")) + (my amountInCents("(1.21)")) + (my amountInCents("(0.54)")) + (my amountInCents("764.79")) + (my amountInCents("(3.79)")) + (my amountInCents("(1.67)")) is not (my amountInCents("1002.20")) then error "YAMI total test failed."
return "All 21 numeric tests passed."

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

on stripLeadingTrailingSpace(txt)
	if txt is "" then return ""
	repeat while txt starts with " " or txt starts with tab
		if length of txt > 1 then set txt to text 2 thru -1 of txt
		if length of txt ² 1 and (txt starts with " " or txt starts with tab) then return ""
	end repeat
	repeat while txt ends with " " or txt ends with tab
		if length of txt > 1 then set txt to text 1 thru -2 of txt
		if length of txt ² 1 and (txt ends with " " or txt ends with tab) then return ""
	end repeat
	return txt
end stripLeadingTrailingSpace

