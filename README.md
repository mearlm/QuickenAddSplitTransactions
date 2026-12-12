Readme Version: __GIT_VERSION__

# Quicken Add Split Transactions

An AppleScript tool designed to automate and streamline adding split transactions to Quicken accounts.
NB: This file uses keyboard automation and will make your computer inaccessible while procewssing an input file;
Attempts to change window focus or type input may corrupt the data entry.  Wait for the Finished dialog to appear.
Also be aware that the keyboard automation, whiie significantly faster than I can retype the transaction data,
is quite slow (~1.3 seconds per new/split transaction entry).

## Version History
* **Version 3.0** (Latest) - Current stable release with final revisions.
* **Version 2.0** - Intermediate feature updates and code refinements.
* **Version 1.0** - Initial release.

## How to Use
1. I use an Excel workbook to generate the command file.  I may add that tool here when it is more stable,
   as it utilized a custom built macro to construct this output.  This tool exports the CSV command file.

   COMMAND FILE SYNTAX
   The command file can execute any of 3 commands:
      NewTransaction - add a new Quicken transaction.  Arguments:
         Date:  the transaction date (I use: mm/dd/yy form; other formats untested)
         Payee: who sent or received these funds.
         Amount: the transaction total amount (i.e. sum of splits)
         Memo: (optional) any text to inform the transaction
        
         e.g., NewTransaction,"07/30/26","Some Payee","1,044.69","Invoice 12345"

      Split - enter a transaction split under this transaction, Arguments:
         Category:  the category you want the transaction split classified under
            (typically these pre-exist in Quicken categories list; new category names are untested)
         Amount:  the split transaction amount; the value may be positive or negative, as appropriate
         Memo: (optional) any text to inform the transaction
         Transfer Account Name: (optional) name of account to transfer the split value into
            Note that transfer split amounts *are* counted in the Total (new) transaction Amount,
            although they do not impact the target account's balance (since the value is transferred elsewhere)

         e.g., Split,"My Category Name","707.20",,
               Split,"My Transfer Category Name","75.53",,"Sales Tax Collected"

      SaveTransaction
         SaveTransaction - the command to close the split editor and prepare for the next new transaction entry

         e.g. SaveTransaction,,,,


      Optional fields may be left blank, but all five field positions must be present in every exported command row,
      including SaveTransaction.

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
      For safety, I use an empty "Upload" account for this purpose.  Once the transaction import has been verified,
      I then use the "Move Transaction" feature in Quicken to shift the imported transactions to their final
      destination account.  If there are errors, the imported transaction set can be easily deleted,
      the command file updated, and the import redone.

      NB: The account display needs to be specified correctly for the import tool to work.  The tool will assume the
      import account shows the Date, Payee, Category, Transfer, and Amount columns from the left, and will fail if
      other arrangements are used because the tool is positonal rather than based on, e.g., column name.  This is
      another reason to inport into an Upload-specific account:  the Quicke Move Transaction command can reconfigure
      the data as appropriate for whatever account layout you prefer, but this insertion automation depends on
      the data enttry columns being as described.  Note that additional columns to the right are irrelevant, as
      the tool only injects values for the fields named.

2. Run the script using the macOS Script Editor or your preferred script launcher, or as a binary appllcation (my preference).
      You will likely need to tweek the Privacy & Security settings for the script to execute properly:
         Accessibility: enabled
         Automation: enabled

         I find after recompiling it is best to toggle these settings off and back on, or, if errors persist,
         removing and reinserting the application control entirely.  YMMV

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
% tccutil reset Accessibility ` osascript -e 'id of app "Quicken Add Split Transaction"'`
% tccutil reset PostEvent ` osascript -e 'id of app "Quicken Add Split Transaction"'`
% tccutil reset AppleEvents ` osascript -e 'id of app "Quicken Add Split Transaction"'`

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
memcghan@michaels-mbp ~ % 

