# Odit

A minimal, private monthly expense tracker for iPhone, built with SwiftUI and SwiftData.

Log a transaction in two ways: **double-tap the back of your iPhone** to open a quick add form, or **share a payment screenshot** from any app and let on-device OCR fill in the details. Everything is stored locally on your phone and can be exported to a spreadsheet (CSV) for any month.

> Built for personal use. No accounts, no servers, no tracking. Your data never leaves the device.

---

## Table of contents

1. [Features](#features)
2. [Screens and interactions](#screens-and-interactions)
3. [How the screenshot logging works](#how-the-screenshot-logging-works)
4. [Tech stack](#tech-stack)
5. [Project structure](#project-structure)
6. [Data model and storage](#data-model-and-storage)
7. [CSV export format](#csv-export-format)
8. [Setup and installation](#setup-and-installation)
9. [Using the app](#using-the-app)
10. [Customization](#customization)
11. [Known limitations](#known-limitations)
12. [Troubleshooting](#troubleshooting)
13. [Ideas for later](#ideas-for-later)

---

## Features

### Logging expenses
- **Quick add form** with amount, payment method, type of expense, and date/time.
- **Double back tap** opens the add form directly (via a Shortcuts action and iOS Back Tap).
- **Share-sheet logging:** share a payment screenshot, PDF receipt or text from any app and Odit reads it, extracts the details and saves the expense automatically.
- **Duplicate protection:** sharing the same screenshot twice logs it only once.

### Fields
| Field | Details |
|---|---|
| Amount | Decimal input in ₹ |
| Payment Method | Dropdown: Slice, GooglePay, Amazon Pay UPI, Paytm, Cred UPI, PhonePe, CreditCard - Rupay, CreditCard - Amazon, CreditCard - StanC |
| Type of Expense | Dropdown: Grocery, Food, Commute, ProtienGoals, Daily Essentials, Misc, Others |
| Custom type | Choosing **Others** shows a text box for your own type (for example "Rent") |
| Bank | UPI payments only. Dropdown: ICICI, SBI, StanC. Hidden for credit cards |
| Merchant | Optional text. Filled automatically from screenshots when it can be read |
| Date and time | Defaults to now. Can be changed. **Future dates and times are blocked** |

### Viewing and organizing
- **Monthly view** with arrows to move between months.
- **Filter toggle:** All, UPI, Credit Card. Any payment method starting with "CreditCard" counts as Credit Card, everything else counts as UPI.
- **Monthly total** that follows the selected filter.
- **Each row shows** the type of expense, merchant (if any), payment method with bank (for UPI), date with time, and amount.

### Managing entries
- **Swipe left to delete.** Full swipe is disabled, so you must tap the red Delete button.
- **Swipe right to edit.** Also tap-to-confirm (no full swipe). The edit form lets you change every field.

### Export
- **Share button** exports the month you are viewing as a CSV file. Save it to Files, or open it in Excel, Numbers or Google Sheets.

### Look and feel
- Dark theme with a black background and a very subtle dark grey gradient.
- Glass-style cards (iOS blur materials) for the total, list rows and buttons.
- Large **Add** button at the bottom left and **Share** button at the bottom right.
- Bold, centered **Odit** title.

---

## Screens and interactions

### Home screen
From top to bottom:
1. **Month switcher:** left and right arrows around the month name.
2. **Filter toggle:** three large buttons (All, UPI, Credit Card).
3. **Total card:** the sum for the selected month and filter.
4. **Expense list:** newest first.
5. **Bottom buttons:** Add (left) and Share/export (right), always above the list and never hiding rows.

### Add Expense form
- The amount field is focused automatically with a decimal keyboard.
- The date row shows the current date and time. Tapping it opens a full calendar with a time picker and a **Done** button. Dates after the current moment are greyed out.
- Save is disabled until the amount is valid (and, for "Others", until a custom type is typed).

### Edit Expense form
Opens pre-filled with the current values. If a stored value is not in a dropdown list (for example a payment method of "Unknown" from a screenshot, or a custom type), it is kept and shown correctly, so nothing is lost when editing.

---

## How the screenshot logging works

Odit includes a **Share Extension** (`OditShare`). When you share an item to Odit:

1. **Read the item.** The extension accepts one image, one file (such as a PDF) or plain text.
   - Image: sent to OCR.
   - PDF: the PDF's own text is used when available, otherwise the first page is rendered and sent to OCR.
   - Text: split into lines.
2. **On-device OCR.** Apple's Vision framework (`VNRecognizeTextRequest`) runs in **accurate** mode with **language correction** on. Words on the same row are joined left to right, and rows are ordered top to bottom. Nothing is uploaded anywhere.
3. **Parse the text** (see rules below).
4. **Save** the expense into the shared Odit database.
5. **Show a short status** ("Logged ₹250.00 / Food · GooglePay") and close.

### Parsing rules

**Amount** (first rule that finds a value wins):
1. Lines containing, in priority order: `grand total`, `net amount`, `amount payable`, `total`, `paid`, `amount`. The last matching line wins because totals sit at the bottom. If that line has no number, the next line is checked (for layouts like "Paid to X" with the amount below).
2. Otherwise the largest amount marked with ₹, Rs or INR.
3. Otherwise the largest number with decimals.
4. Last resort: a line containing only a number (when OCR dropped the ₹ symbol).

**Lines ignored for amounts:** reference or transaction IDs, UTR, order IDs, UPI IDs, balances, subtotals, cashback, rewards, card "ending" digits and masked numbers (xxxx).

**Merchant:** text after "Paid to", "Payment to" or "Sent to" (or the next line if the name is on its own line).

**Date and time:** the first date found that is not in the future (detected with Apple's `NSDataDetector`). Falls back to the current time.

**Payment method hints** (matched in the OCR text): Google Pay, PhonePe, Paytm, Slice, Cred, Amazon Pay. Otherwise saved as `Unknown`.

**Bank hints:** ICICI, SBI or State Bank, Standard Chartered. Otherwise left blank.

**Category hints:** merchant keywords such as Zomato and Swiggy (Food), Blinkit and BigBasket (Grocery), Uber and Ola (Commute). Otherwise `Misc`.

### Duplicate protection
Each shared item gets an ID made from a SHA-256 hash of the text that was read. If an expense with the same ID already exists, Odit shows "Already logged" and saves nothing.

### When the amount cannot be found
The status sheet stays open for a few seconds, shows an error, and **copies the OCR text to the clipboard** so it can be inspected and the parser improved. (This clipboard line in `ShareViewController.swift` can be deleted once parsing works well for you.)

---

## Tech stack

| Area | Technology |
|---|---|
| Language | Swift |
| UI | SwiftUI |
| Storage | SwiftData (SQLite), stored in an App Group container |
| OCR | Apple Vision (`VNRecognizeTextRequest`), on-device |
| PDF text | PDFKit |
| Back tap | App Intents plus Shortcuts plus iOS Back Tap |
| Share sheet | iOS Share Extension (`com.apple.share-services`) |
| Hashing | CryptoKit (SHA-256) |
| Regex | Swift Regex (`#/.../#` literals) |
| Minimum iOS | 17.0 |

---

## Project structure

```
Odit/
├── Odit/                         (main app target)
│   ├── OditApp.swift             App entry point, attaches the shared database
│   ├── ContentView.swift         Home screen: month, filter, total, list, bottom buttons, CSV export
│   ├── AddExpenseView.swift      Add form
│   ├── EditExpenseView.swift     Edit form
│   ├── AddExpenseIntent.swift    App Intent used by the Back Tap shortcut
│   └── Assets
│
├── OditShare/                    (Share Extension target)
│   ├── ShareViewController.swift Reads the shared item, runs OCR and saves
│   └── Info.plist                Declares what the extension accepts (image, file, text)
│
└── Shared (compiled into BOTH targets)
    ├── Expense.swift             Data model and dropdown lists (Options)
    ├── SharedStore.swift         Shared database location and one-time migration
    ├── ReceiptOCR.swift          Vision OCR, returns text rows top to bottom
    ├── ReceiptParser.swift       Extracts amount, merchant, date and hints
    └── ExpenseLogger.swift       Saves a parsed expense and skips duplicates
```

The Shared files must have **Target Membership** ticked for both `Odit` and `OditShare`.

---

## Data model and storage

### Expense
| Property | Type | Notes |
|---|---|---|
| `amount` | Double | In ₹ |
| `paymentMethod` | String | One of the dropdown values, or `Unknown` |
| `category` | String | A listed type or a custom one |
| `date` | Date | Includes time |
| `bank` | String | Empty for credit cards or when unknown |
| `merchant` | String | Empty when unknown |
| `clientRequestID` | String | Duplicate-protection ID for screenshot entries. Empty for manual entries |

New properties have default values, so adding them never breaks or loses existing data.

### Where data lives
- The database is a SwiftData store named `Odit.store` inside an **App Group** container, so the app and the Share Extension read and write the same data.
- On first launch after the share feature was added, `SharedStore` **copies** the older database (`default.store`) into the shared location. The old files are left in place as a backup.
- Data persists across app restarts and updates. **Deleting the app deletes the data**, so export CSVs first if you ever need to reinstall from scratch.

### Privacy
- No network calls, no analytics, no accounts.
- Screenshots are processed on the device and are not stored by Odit. Only the extracted fields are saved.

---

## CSV export format

Exports the month currently shown on the home screen, ordered oldest to newest.

```
Date,Time,Amount,Payment Method,Bank,Type of Expense,Category
```

| Column | Meaning |
|---|---|
| Date, Time | When the expense happened |
| Amount | Number, no currency symbol |
| Payment Method | For example `PhonePe` |
| Bank | UPI bank, blank otherwise |
| Type of Expense | For example `Food` or a custom type |
| Category | `UPI` or `Credit Card` |

The file is named `Odit-<Month Year>.csv` and opens directly in Excel, Numbers and Google Sheets. The merchant is not included in the export.

---

## Setup and installation

### Requirements
- A Mac with Xcode (a version that supports iOS 17 or newer)
- An iPhone running iOS 17 or newer
- An Apple ID. A free account works for personal installs.

### Build steps
1. Open the project in Xcode and set both targets (`Odit` and `OditShare`) to **iOS 17.0** minimum.
2. Under **Signing & Capabilities**, choose your team for both targets.
3. Add the **App Groups** capability to both targets, using the same group name (for example `group.com.yourname.Odit`).
4. Put that same group name in `SharedStore.swift` (`groupID`).
5. Make sure the Shared files have both targets ticked under **Target Membership**.
6. Plug in the iPhone, select it as the run destination with the **Odit** scheme, and press **Run** (⌘R).
7. First install only: on the iPhone go to **Settings → General → VPN & Device Management**, and trust your developer profile.
8. Turn on **Developer Mode** on the iPhone (**Settings → Privacy & Security → Developer Mode**) if iOS asks for it.

### Installing without the cable
After the first cable install: in Xcode, open **Window → Devices and Simulators**, select the iPhone and tick **Connect via network**. With the Mac and iPhone on the same Wi-Fi, you can then Run wirelessly.

### Free account note
Apps signed with a free Apple ID **expire after 7 days**. Run the project again from Xcode to refresh it. Your data is kept as long as you install over the existing app and do not delete it first. A paid Apple Developer account removes this limit and allows TestFlight installs.

### Set up double back tap
1. Open **Shortcuts → + → Add Action**, search **Odit**, and choose **Add Expense**. Save it.
2. Go to **Settings → Accessibility → Touch → Back Tap → Double Tap** and choose that shortcut.

### Enable Odit in the share sheet
The first time: open any share sheet, scroll the app row to the end, tap **More**, and switch Odit on (optionally drag it to the top).

---

## Using the app

| I want to... | Do this |
|---|---|
| Add an expense quickly | Double-tap the back of the phone, or tap the **+** button |
| Log from a payment screenshot | Share the screenshot (or receipt) and choose **Odit** |
| See one payment type | Tap **UPI** or **Credit Card** at the top |
| Switch month | Use the arrows beside the month name |
| Edit an entry | Swipe right on the row, tap **Edit** |
| Delete an entry | Swipe left on the row, tap **Delete** |
| Export a month | Open that month, tap the **Share** button, save the CSV |
| Change the date of a new expense | Tap the Date & Time row in the form, then **Done** |

---

## Customization

| What | Where |
|---|---|
| Payment methods, expense types, banks | `Options` enum in `Expense.swift` |
| Rule for "Credit Card" vs "UPI" | `isCreditCard` in `Expense.swift` (payment method must start with `CreditCard`) |
| Payment app, bank and category keywords for screenshots | The hint lists at the bottom of `ReceiptParser.swift` |
| Which words mark the final amount | `priorityKeywords` in `ReceiptParser.swift` |
| Which lines are ignored for amounts | `ignoredLine` in `ReceiptParser.swift` |
| Background colors | The `LinearGradient` in `ContentView.swift` |
| Bottom button size | The `64` values in the `.safeAreaInset` block in `ContentView.swift` |
| Title size | The `28` in the toolbar title in `ContentView.swift` |

If you rename a payment method or type, older entries keep the old name. Edit them if you want them to match.

---

## Known limitations

- **7-day expiry** on free Apple ID installs (see Setup).
- **OCR is not perfect.** The ₹ symbol is sometimes misread, and unusual layouts may be parsed wrongly. Check the first few auto-logged entries.
- **Payment method is only detected** if the app name appears in the screenshot text. Otherwise it is saved as `Unknown` (editable afterwards).
- **Credit cards are not auto-detected** from screenshots. Edit the entry if needed.
- **The detected bank may be the receiver's bank** on some screens. Edit if wrong.
- **Links cannot be read.** If a payment app shares only a link, use a screenshot instead.
- **CSV values are not quoted.** A custom type or payment value containing a comma would shift columns in the export.
- **The app and the share extension are separate processes.** If a screenshot-logged expense does not appear straight away, swipe the app away and reopen it.
- **Single currency (₹) and a single device.** No cloud sync or backup beyond what iOS itself provides.

---

## Troubleshooting

**Odit does not show in the share sheet**
- Scroll to the end of the app row, tap **More**, and switch Odit on.
- Confirm the share item is an image, PDF or text. Try a screenshot shared from Photos first.
- Check the OditShare target's **Minimum Deployments** is at or below your iPhone's iOS version.
- Check `OditShare.appex` is listed under the Odit target's **Embedded Content**.
- Restart the iPhone to refresh the share list.

**"Couldn't find an amount"**
The text that was read is copied to the clipboard. Paste it somewhere to see what the OCR read, then adjust the keyword lists in `ReceiptParser.swift` if needed.

**Build error: "contents of file is not a dictionary" (Info.plist)**
`OditShare/Info.plist` must be a full plist with a root `<dict>` containing the `NSExtension` entry. Do not paste only the `NSExtension` block into an empty file.

**Build error in `ExpenseLogger.swift` about `fetchCount` or `FetchDescriptor`**
Use `#Predicate<Expense>` with the type named, and `import Foundation` and `import SwiftData` at the top.

**App Group errors at launch**
The group name must be identical in both targets' capabilities and in `SharedStore.groupID`.

**App stopped opening after 7 days**
Run it again from Xcode to re-sign it.

**Data safety**
Do not delete the app to "reinstall" it, because that removes the data. Install over the top, and export CSVs regularly as a backup.

---

## Ideas for later

- Auto-detect which credit card was used.
- Per-category totals and a simple chart.
- Budget limits with an alert.
- Merchant column in the CSV export, with proper quoting.
- Automatic backup of the database to iCloud Drive or Files.
- A widget showing the month's total.
