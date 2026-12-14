Readme Version: __GIT_VERSION__

# Quicken Add Split Transactions

An AppleScript tool designed to automate and streamline adding split transactions to Quicken accounts.
NB: This file uses keyboard automation and will make your computer inaccessible while processing an input file;
Attempts to change window focus or type input may corrupt the data entry.  Wait for the Finished dialog to appear.
Also be aware that the keyboard automation, while significantly faster than I can retype the transaction data,
is quite slow (~1.3 seconds per new/split transaction entry, historically).

## Version History
* **Version 3.0** - Current stable release with latest revisions.
* **Version 2.0** - Intermediate feature updates and code refinements.
* **Version 1.0** - Initial release.

## How to Use
1. I use an Excel workbook to generate the command file.  I may add that tool here when it is more stable,
   as it utilized a custom built macro to construct this output.  This tool exports the CSV command file.

   COMMAND FILE SYNTAX
   The command file can execute any of 3 commands:
      NewTransaction - add a new Quicken transaction.  Arguments:
         Date:  the transaction date (I use: mm/dd/yy form; other formats untested).
         Payee: who sent or received these funds.
         Amount: the transaction total amount (i.e. sum of splits).
         Memo: (optional) any text to inform the transaction; this field position is required.
        
         e.g., NewTransaction,"07/30/26","Some Payee","1,044.69","Invoice 12345"

      Split - enter a transaction split under this transaction, Arguments:
         Category:  the category you want the transaction split classified under
            (typically these pre-exist in Quicken categories list; new category names are untested)
         Amount:  the split transaction amount; the value may be positive or negative, as appropriate
         Memo: (optional) any text to inform the transaction
         Transfer Account Name: (optional) name of account to transfer the split value into
            Note that transfer split amounts *are* counted in the Total (new) transaction Amount,
            although they do not impact the target account's balance (since the value is transferred elsewhere)

         e.g., Split,"My Category Name","707.20"e
               Split,"My Transfer Category Name","75.53",,"Sales Tax Collected"

      SaveTransaction
         SaveTransaction - the command to close the split editor and prepare for the next new transaction entry
         All four arguments to SaveTransaction must be empty.

         e.g. SaveTransaction,,,,

      Optional fields may be left blank, but all five field positions must be present in every exported command row,
      (including SaveTransaction).

      Transaction structure:
	     Every NewTransaction must be followed by at least one Split instruction and terminated by SaveTransaction.

      Example Transaction (optional memo, transfer account):
         NewTransaction,"07/30/26","Some Payee","1,044.69","Invoice 12345"
         Split,"My Category Name","707.20","Purchased supplies",
         Split,"My Other Category Name","261.96",,
         Split,"My Transfer Category Name","75.53",,"Sales Tax Collected"
         SaveTransaction,,,,

      AMOUNT SIGN CONVENTION:
      The current implementation reverses the signs of all transaction and split amounts before entering them
      into Quicken. This accommodates invoice data in which purchases are represented as positive amounts and
      discounts or credits as negative amounts. Accounting-style negative values enclosed in parentheses are also
      recognized.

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

      NB: The account display needs to be specified correctly for the import tool to work.  The tool will assume the
      import account shows the Date, Payee, Category, Amount, Memo and Transfer columns from the left, and will fail if
      other arrangements are used because the tool is positional rather than based on, e.g., column name.  This is
      another reason to import into an Upload-specific account:  the Quicken Move Transaction command can reconfigure
      the data as appropriate for whatever account layout you prefer, but this insertion automation depends on
      the data entry columns being as described.  Note that any additional columns to the right may be problemtic, as
      the tool needs to transit over those fields to enter split data.

3. Run the script using the macOS Script Editor or your preferred script launcher, or as a binary appllication (my preference).
      You will likely need to tweak the Privacy & Security settings for the script to execute properly:
         Accessibility: enabled
         Automation: enabled

         I find after recompiling it is best to toggle these settings off and back on, or, if errors persist,
         removing and reinserting the application control entirely.  YMMV

      Running the script will open the Import Confirmation Dialog.  This indicates:
         1. Preflight (file) validation successful.
         2. File statistics: # Transactions, # Split Instructions
         3. Selected Sign convention: See below.
         4. Source positive, negative and net amounts.
         5. Resulting Quicken inflow, outflow and net amounts.
            NB: the monetary summary is calculated from the top-level transaction amounts only.
                The individual splits are not counted again.
         6. Source-to-Quicken amount conversions for the first three transactions.
         7. Reminder to select the Import account and verify the register layout.

      Emergency termination:
         Document Command-period in Script Editor and Force Quit for the compiled application, with a warning that
         neither rolls back previously entered transactions.

      Button Behavior: Three buttons appear at the panel bottom; select to:
         Cancel      - Exits without entering transactions or archiving the file.
         Flip Signs	- Reverses the selected convention and redisplays the summary.
         Import      - Proceeds using the currently displayed convention.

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
                +8.7         +8.79              −8.79
                  .5         +0.50              −0.50
                 0           +0.00              +0.00

         FIELD VALIDATION
            Each data row is checked to ensure the correct number of fields are present.  Preflight validation fails
            when an incorrect row length is found for NewTransaction, Split, and SaveTransaction data rows.

         Input file format:
            Input files are UTF-8 CSV or text files. Blank lines, comment lines beginning with #, and empty
            Excel-exported command rows are ignored. A CSV column header is not currently supported.

         COMPLETION AND FILE ARCHIVING
            Following completion of the data entry sequence, the input command file is moved into the Quicken_Archive
            folder within the user's Downloads folder.
            A date and time suffix is appended to the filename to distinguish successive imports.
            Files that fail preflight validation or are cancelled at the Import Confirmation dialog are not archived.
            If archiving fails after data entry has completed, the completion dialog reports the archive failure. De not
            automatically reimport the file, as its transactions may already have been entered into Quicken.
            The completion dialog confirms that the automation sequence has completed. The imported transactions should
            still be independently verified in Quicken before being moved to their destination account.
  
DEVELOPER NOTES

## AppleScript Source Encoding
    All .applescript source files maintained in this repository must use UTF-8 encoding. Script Editor may save plain-text
    AppleScript source files using UTF-16, which causes Git to treat them as binary files and prevents meaningful source
    comparisons.

    Before committing changes made using Script Editor, verify the source encoding using the macOS file command.
    Convert UTF-16 source files back to UTF-8 using iconv when necessary.

    Command-line compilation using osacompile is preferred when verifying source compilation without modifying the
    original source file.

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
    10. Investigate any differences, including transaction ordering, before accepting the test as successful.
    11. Clear the Import account before executing another regression test. If transfers were created, verify that their
        corresponding entries have also been removed.

    The Quicken register export includes the following fields:

       Scheduled, Split, Date, Payee, Category, Amount, Memo/Notes, Transfer

    These fields permit direct verification of transaction data, split structure, monetary amounts, category assignments,
    memos, and transfer account assignments.

    The reference export should not be replaced merely because a subsequent test produces different results.
    Any intentional changes to expected output must be reviewed and documented.

### Regression Datasets

    The initial regression dataset consists of YAMI invoice transactions. Additional datasets should be maintained as
    functionality expands, including Toast transactions, mixed-sign amounts, ordinary transactions, mixed ordinary and
    split transactions, and invalid command files.

    Previously successful regression tests should be repeated following changes that could affect existing functionality.

<save>
         Transfer: (optional) the name of a transfer accoount for this transaction; this field position is required.
            [Transfer in NewTransaction is an experimental feature and may produce unexpected results.]
</save>
