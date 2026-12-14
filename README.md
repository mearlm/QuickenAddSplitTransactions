Readme Version: __GIT_VERSION__

# Quicken Add Split Transactions

An AppleScript tool designed to automate and streamline adding both ordinary and split transactions to
Quicken accounts.
NB: This tool uses keyboard automation and will make your computer inaccessible while processing an input file;
attempts to change window focus or type input may corrupt the data entry.  Wait for the Finished dialog to appear.
Also be aware that the keyboard automation, while significantly faster than I can retype the transaction data,
it is still relatively slow.

## Version History
* **Version 3.0** - Current stable release with latest revisions.
* **Version 2.0** - Intermediate feature updates and code refinements.
* **Version 1.0** - Initial release.

## How to Use
1. I use an Excel workbook to generate the command file.  I may add that tool here when it is more stable,
   as it utilizes a custom-built macro to construct this output.  This tool exports the CSV command file.

   COMMAND FILE SYNTAX
   The Split Transaction command line(s) can execute any of three commands:
      NewTransaction - start a new Quicken split transaction.  Arguments:
         Date:  the transaction date (I use: mm/dd/yy form; other formats untested).
         Payee: who sent or received these funds.
         Amount: the transaction total amount (i.e. sum of splits).
         Memo: (optional) any text to inform the transaction; this field position is required.
      Note that Category _is not entered_ as it will be converted to Split automatically by Quicken.

         e.g., NewTransaction,"07/30/26","Some Payee","1,044.69","Invoice 12345"

      Split - enter a transaction split within this transaction.  Arguments:
         Category:  the category you want the transaction split classified under
            (typically these already exist in Quicken's categories list; new category names are untested)
         Amount:  the split transaction amount; the value may be positive or negative, as appropriate
         Memo: (optional) any text to inform the transaction
         Transfer Account Name: (optional) name of account to transfer the split value into
            Transfer split amounts are included in the total NewTransaction amount. Quicken creates a corresponding
            linked transaction in the specified transfer account.

         e.g., Split,"My Category Name","707.20",,
               Split,"My Transfer Category Name","75.53",,"Sales Tax Collected"

      SaveTransaction
         SaveTransaction - the command to close the split editor and prepare for the next new transaction entry
         All four arguments to SaveTransaction must be empty.

         e.g. SaveTransaction,,,,

      Optional fields may be left blank, but all five field positions must be present in every exported split-command
      row, including SaveTransaction.

      Split Transaction structure:
         Every split-transaction NewTransaction must be followed by at least one Split instruction and terminated
         by SaveTransaction.  (See also: ordinary-transaction NewTransaction command, below)

      Example Transaction (optional memo, transfer account):
         NewTransaction,"07/30/26","Some Payee","1,044.69","Invoice 12345"
         Split,"My Category Name","707.20","Purchased supplies",
         Split,"My Other Category Name","261.96",,
         Split,"My Transfer Category Name","75.53",,"Sales Tax Collected"
         SaveTransaction,,,,

   The Ordinary Transaction command line has seven fields (one command and six data fields).

      NewTransaction - enter a new ordinary Quicken transaction.
      Arguments:
         Date: The transaction date (mm/dd/yy; other formats untested).
         Payee: Who sent or received these funds.
         Category: (optional) The Quicken category classifying the transaction. A blank value leaves the
            transaction uncategorized.
         Amount: The transaction amount.
         Memo: (optional) Any text describing the transaction.
         Transfer: (optional) The name of a transfer account sourcing or receiving funds for this transaction.
      All seven field positions must be present, even when optional fields are empty.
      Ordinary transactions are saved automatically and do not require a SaveTransaction instruction.

      Example Transactions (optional memo, transfer account)
         Command,Date,Payee,Category,Amount,Memo,Transfer
         NewTransaction,10/6/26,FACEBK *SWEEG96NP4 650-543-7818 CA,6010:Advertising Expense,(8.79), SB-MCM ,
         NewTransaction,10/7/26,CHEFSTORE 7520 RENO NV,,(131.86), SB-MCM ,
         NewTransaction,10/7/26,YIMS MARKET SPARKS NV,,(7.93), SB-MCM ,

      Note that a column header may optionally be included in the command file; it is ignored by the loader.

   Mixed input files (containing both Split and Ordinary Transactions) are allowed. Simply follow the
   appropriate command line syntax for the transaction to be entered.  As a side note, Ordinary transactions
   may be entered using Split Transaction syntax if only a single split is present in the transaction.
   The top-level transaction category is set using the Category from the Split entry.  Due to data
   validation rules, both the Split and top-level Transaction amount must be equal and have the same sign.

   AMOUNT SIGN CONVENTION:
   After validation, an Import Confirmation dialog displays file statistics, monetary totals, examples of
   source-to-Quicken amount conversions, and a colored sign convention indicator.
      🔴 Reverse source signs (default) negates all input amounts.
      🟢 Preserve source signs retains all input amount signs.
   Use the Flip Signs button to select the convention appropriate for the input data. Verify the projected Quicken
   inflows, outflows and net amount before proceeding.

   QUICKEN AUTOCOMPLETION:
   Quicken may autocomplete a Payee or Category using a matching entry from its existing list. After entering the supplied value, QAST issues a Forward Delete keystroke (key code 117) to remove any highlighted autocomplete suffix without deleting the supplied characters.

   Quicken may also populate a Category based on the selected Payee. QAST clears this suggested Category before entering the supplied Category value. This ensures that an empty Category in the input file remains uncategorized.

   These protections prevent unwanted Quicken suggestions from overriding the supplied transaction data.

2. Open Quicken and select the account where the transactions should be imported as the active account.
      For safety, I use an empty "Import" account for this purpose.  Once the transaction import has been verified,
      I then use the "Move Transaction" feature in Quicken to shift the imported transactions to their final
      destination account.  If there are errors, the imported transaction set can be easily deleted,
      the command file updated, and the import redone.

      REQUIRED Quicken Register Layout
      The import account must present its editable fields in the following keyboard navigation order:

         Date → Payee → Category → Amount → Memo → Transfer

      Non-editable columns, such as Attachment and Balance, may be present provided they do not alter the expected
      keyboard navigation sequence. Additional editable columns, such as Tags, may interfere with the automation.
      The tool relies on positional keyboard navigation rather than identifying fields by name. Changes to the register
      layout may therefore result in incorrect data entry.

      For safety, use a dedicated, initially empty Import account. After verifying the imported transactions,
      use Quicken's Move Transactions feature to move them to their intended destination account.

3. Run the script using the macOS Script Editor or your preferred script launcher, or as a compiled appllication.
      You will likely need to tweak the Privacy & Security settings for the script to execute properly:
         Accessibility: enabled
         Automation: enabled

         I find after recompiling it is best to toggle these settings off and back on, or, if errors persist,
         removing and reinserting the application control entirely.  YMMV

      Running the script will open the Import Confirmation Dialog.  This indicates:
         1. Preflight (file) validation successful.
         2. File statistics: # Ordinary Transactions, # Split Transactions, # Split Instructions
         3. Selected Sign convention: See below.
         4. Source positive, negative and net amounts.
         5. Resulting Quicken inflow, outflow and net amounts (reflecting current sign convention selection).
            NB: the monetary summary is calculated from the top-level transaction amounts only.
                The individual splits are not counted again.
         6. Source-to-Quicken amount conversions for the first three transactions (also reflecting sign convention).
         7. Reminder to select the Import account and verify the register layout.

      Emergency termination:
         - Script Editor: Command-period.
         - Terminal (osascript): Control-C.
         - Compiled application: Force Quit (Command-Option-Escape).
         Emergency termination does not roll back previously entered transactions. Inspect the Import register and
         remove any incomplete or unwanted transactions, including associated linked transfers, before attempting
         another import.

      Button Behavior: Three buttons appear at the panel bottom; select to:
         Button                  Behavior
         Cancel                  Exits without entering transactions or archiving the file.
         Flip Signs              Reverses the selected convention and redisplays the summary.
         🔴 Import Reversed      Proceeds with all source amount signs reversed.
         🟢 Import Preserved     Proceeds with all source amount signs unchanged.

      Only one of the two Import buttons is displayed at any given time.

      AMOUNT SIGN CONVENTION
         The sign convention is selectable in the Import Confirmation dialog and applies uniformly to all transaction
         and split amounts.
         - Reverse source signs (default): Reverses all input amount signs before entering them into Quicken.
           This accommodates invoice data in which purchases are represented as positive amounts and discounts or
           credits as negative amounts.
         - Preserve source signs: Retains the signs specified in the input file. This accommodates bank and credit
           card transaction data that already uses the appropriate Quicken sign convention.
         The selected convention applies to the entire command file. Each new execution defaults to Reverse source signs.

      AMOUNT FORMATS AND VALIDATION
         Amounts may be expressed using standard US currency notation, including optional dollar signs, properly grouped
         thousands separators, explicit positive or negative signs, and accounting-style parentheses for negative values.
         Amounts must not contain more than two decimal places. Invalid numeric representations are rejected during
         preflight validation.
         All monetary validation and reconciliation are performed using integer cents, eliminating floating-point
         rounding discrepancies. The sum of the split amounts must exactly equal the corresponding NewTransaction amount.
         Amounts entered into Quicken are normalized to include an explicit sign and two decimal places.

      EXAMPLES
         Input Value   Preserve signs     Reverse signs
           1044.69     +1044.69           −1044.69
         $1,044.69     +1044.69           −1044.69
             (8.79)	     −8.79              +8.79
             -8.79        −8.79              +8.79
             +8.7         +8.70              −8.70
               .5         +0.50              −0.50
              0           +0.00              +0.00

      FIELD VALIDATION
         Each data row is checked to ensure the correct number of fields are present.  Preflight validation fails
         when an incorrect row length is found for NewTransaction, Split, and SaveTransaction data rows.

      Input file format:
         Input files are UTF-8 CSV or text files. Blank lines, comment lines beginning with #, and empty
         Excel-exported command rows are ignored. The following optional CSV column header is recognized:
           Command,Date,Payee,Category,Amount,Memo,Transfer

         Command records must contain exactly the number of fields required by their respective formats.
         Excel limitation: Mixed-format command files contain both five-field and seven-field records. Standard
         Excel CSV exports may pad five-field records with additional empty fields, causing QAST to misinterpret
         or reject them.  Mixed-format CSV files should therefore be edited using a plain-text editor such as 
         Visual Studio Code or generated using a command-aware CSV export routine.

      COMPLETION AND FILE ARCHIVING
         Following completion of the data entry sequence, the input command file is moved into the Quicken_Archive
         folder within the user's Downloads folder.
         A date and time suffix is appended to the filename to distinguish successive imports.
         Files that fail preflight validation or are cancelled at the Import Confirmation dialog are not archived.
         If archiving fails after data entry has completed, the completion dialog reports the archive failure. Do not
         automatically reimport the file, as its transactions may already have been entered into Quicken.
         The completion dialog confirms that the automation sequence has completed. The imported transactions should
         still be independently verified in Quicken before being moved to their destination account.
         Total upload time and average time per entry are reported. For performance measurement, an entry is either
         a seven-field NewTransaction instruction or an individual Split instruction. Five-field NewTransaction and
         SaveTransaction instructions are not counted separately.

## Performance Benchmarks
   Regression dataset      Transactions   Entry items   Upload time   Seconds/entry
   Invoice Master Generic  17             17             39 s         2.29
   YAMI                    39             92            246 s         2.67
  
DEVELOPER NOTES

## AppleScript Source Encoding
All .applescript source files maintained in this repository must use UTF-8 encoding. Script Editor may save plain-text
AppleScript source files using UTF-16, and occasionally Mac Roman, either of which causes Git to treat them as binary
files and prevents meaningful source comparisons.

Before committing changes made using Script Editor, verify the source encoding using the macOS file command.
Convert UTF-16 or Mac Roman source files back to UTF-8 using iconv when necessary (or VS Code tools, as appropriate).

Command-line compilation using osacompile is preferred when verifying source compilation without modifying the
original source file.

Useful Terminal Commands
    file "Quicken Add Split Transactions.applescript"
    osacompile -o /tmp/QAST.scpt \
        "Quicken Add Split Transactions.applescript"
    osascript /tmp/QAST.scpt

## macOS Permissions and Application Signing
The problem was specifically that Script Editor and the exported Quicken Add Split Transaction.app are different macOS security clients. The exported application had been rebuilt/replaced, while Accessibility still had an authorization associated with the previous copy.
1. Go to System Settings → Privacy & Security → Accessibility.
2. Remove Quicken Add Split Transaction entirely from the Accessibility list — not merely switch it off.
3. Add the current /Applications/Quicken Add Split Transaction.app back to Accessibility.
4. Turn it on.
5. Under Privacy & Security → Automation, verify Quicken Add Split Transaction is allowed to control System Events. We did have to toggle that permission off/on during the previous troubleshooting.
6. Completely quit and relaunch Quicken Add Split Transaction, then rerun the import. Permission approval doesn't revive an execution that already failed.
We specifically concluded that Input Monitoring and Full Disk Access were not required, so I wouldn't start adding unrelated permissions.

Be sure to publish with:
    Where: Applications
    File Format: Application
    Options: <none>
    Code Sign: Sign to Run Locally

If the above fails, try the following:
% tccutil reset Accessibility `osascript -e 'id of app "Quicken Add Split Transaction"'`
% tccutil reset PostEvent `osascript -e 'id of app "Quicken Add Split Transaction"'`
% tccutil reset AppleEvents `osascript -e 'id of app "Quicken Add Split Transaction"'`

This should result in the message:
“Quicken Add Split Transaction” wants access to control “System Events”. Allowing control will provide access to documents and data in “System Events”, and to perform actions within that app.
This script needs to control other applications to run.
Allow this access.
Check Privacy & Security > Accessibility and ensure the app is still allowed to control the computer, and Automation > System Events remains allowed also.

Check app signing (EXAMPLE OUTPUT):
memcghan@michaels-mbp ~ % codesign -d -r- "/Applications/Quicken Add Split Transaction.app" 
Executable=/Applications/Quicken Add Split Transaction.app/Contents/MacOS/applet
# designated => cdhash H"19098dee3267dbdf537b86c06892eda9d0d9fd4b" or cdhash H"041d0934e07231213be467db4531dc22c310d454" or cdhash H"2d1b73dfa3a79971a0492f65e3bffd173894c62c" or cdhash H"acbaecf319e64784a9c43be2f4a5e0d7ddd17739"
memcghan@michaels-mbp ~ % codesign -dv --verbose=4 "/Applications/Quicken Add Split Transaction.app" 2>&1 | grep -E "Signature|Authority|Identifier|TeamIdentifier|CDHash"
Identifier=com.apple.ScriptEditor.id.Quicken-Add-Split-Transaction
CandidateCDHash sha1=19098dee3267dbdf537b86c06892eda9d0d9fd4b
CandidateCDHashFull sha1=19098dee3267dbdf537b86c06892eda9d0d9fd4b
CandidateCDHash sha256=041d0934e07231213be467db4531dc22c310d454
CandidateCDHashFull sha256=041d0934e07231213be467db4531dc22c310d454cfac83a6c582075e6a37255e
CDHash=041d0934e07231213be467db4531dc22c310d454
Signature=adhoc
TeamIdentifier=not set

## REGRESSION TESTING

Regression testing is performed at three levels: standalone numeric tests, command file preflight validation, and end-to-end Quicken transaction verification.

### Numeric Tests

    The `Quicken Amount Tests.applescript` script provides standalone regression tests for monetary amount parsing,
    formatting, sign reversal, invalid input rejection, and integer-cents reconciliation.

    These tests should be executed whenever changes are made to the monetary processing routines.

### Preflight Validation Tests

    The validation test files intentionally contain malformed commands, invalid monetary values, incorrect field counts,
    unbalanced split amounts, or invalid transaction structures.

    Each test should produce the expected validation error without entering transactions into Quicken or archiving
    the input file.

    The Validation Test Results workbook documents the observed error dialogs for the established test cases.

    These tests should be repeated whenever changes are made to command parsing, monetary validation, or transaction
    structure validation.

### End-to-End Import Tests

    Each regression dataset should include:

    - The original CSV command file.
    - A verified reference CSV export from Quicken.
    - The expected sign convention, transaction count, split instruction count, and net transaction amount.

    The reference export should be independently verified before being accepted as the expected result for subsequent tests.

    **Test Procedure**

     1. Open Quicken and select the dedicated Import account.
     2. Verify that the Import account is empty and that its register columns are correctly arranged.
     3. Copy the regression command file to the Downloads folder, retaining the original test fixture.
     4. Execute the AppleScript and select the test command file.
     5. Verify the Import Confirmation dialog statistics and select the appropriate sign convention.
     6. Execute the import and verify that the completion dialog reports the expected transaction count and successful
        file archiving.
     7. Export the Import account transaction register from Quicken as a CSV file.
     8. Verify that the exported net transaction total matches the expected net amount displayed in the Import Confirmation
        dialog.
     9. Compare the exported CSV file against the verified reference export using Beyond Compare.
    10. Investigate any differences before accepting the test as successful.
        For example, in Quicken register export files, report creation timestamps and transaction ordering may differ
        between exports without indicating a data error. Beyond Compare's column comparison and sorting capabilities
        may be used to isolate meaningful differences.
    11. Clear the Import account before executing another regression test. If transfers were created, verify that their
        corresponding entries have also been removed.

    The Quicken register export includes the following fields:

       Scheduled, Split, Date, Payee, Category, Amount, Memo/Notes, Transfer

    These fields permit direct verification of transaction data, split structure, monetary amounts, category assignments,
    memos, and transfer account assignments.

    The reference export should not be replaced merely because a subsequent test produces different results.
    Any intentional changes to expected output must be reviewed and documented.

### Regression Datasets

    The initial regression dataset consists of YAMI invoice transactions and a set of Bank Account ordinary transactions.
    A special (synthetic data) mixed split/ordinary dataset is provided in the tests folder along with a subfolder of
    validation tests that exercise the Preflight validation (failure) rules.

    Metric                     YAMI          Invoice Master Generic        Mixed Test
    Sign convention            Reverse       Preserve                      Reverse
    Transactions               39            17                            4
    Ordinary transactions      12            17                            3
    Split transactions         27             0                            1
    Split instructions         92             0                            2
    Performance entry count    92            17                            5
    Quicken net amount        −9,216.96     −961.63                       +5.13

    Additional datasets should be maintained as functionality expands, including Toast transactions, mixed-sign amounts, mixed ordinary and split transactions, and invalid command files.

    Note: especially useful results for the above tests are (register) exports of the uploaded transactions, which
    are saved in the results folder.

    Previously successful regression tests should be repeated following changes that could affect existing functionality.
    These may then be tested against the preserved results, noted above.
