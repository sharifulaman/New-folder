# Takzo (ট্যাকজো): requirements and design guide

A personal expense app for Bangladesh. It reads bank and mobile wallet SMS, listens to your voice, and shows where your money goes and how many days until you can buy something.

| | |
|---|---|
| **App name** | Takzo · ট্যাকজো |
| **For** | Personal use, one person, one Android phone |
| **Built with** | Flutter, Riverpod, Drift (database on the phone), a little Kotlin for SMS |
| **Backend** | None |
| **AI** | None in version 1 |
| **Installed from** | Direct APK file, not the Play Store |
| **Languages** | English and Bangla |
| **App ID** | `com.shabbirashab.takzo`. Do not change it after the first install. |
| **Version of this file** | 1.1, 23 December 2026 |

## Contents

1. [Start here](#1-start-here)
2. [What is in this folder](#2-what-is-in-this-folder)
3. [Rules that must never be broken](#3-rules-that-must-never-be-broken)
4. [Find any screen](#4-find-any-screen)
5. [Design system](#5-design-system)
6. [What each screen does](#6-what-each-screen-does)
7. [How SMS reading works](#7-how-sms-reading-works)
8. [How voice works](#8-how-voice-works)
9. [Money rules](#9-money-rules)
10. [Database](#10-database)
11. [App structure and packages](#11-app-structure-and-packages)
12. [Android details](#12-android-details)
13. [Updates without the Play Store](#13-updates-without-the-play-store)
14. [Build plan, step by step](#14-build-plan-step-by-step)
15. [Tests](#15-tests)
16. [Feature ideas for later](#16-feature-ideas-for-later)
17. [Still to decide](#17-still-to-decide)

---

## 1. Start here

**What you need on your computer**

1. [VS Code](https://code.visualstudio.com) with the **Flutter** extension
2. [Flutter SDK](https://docs.flutter.dev/get-started/install)
3. [Android Studio](https://developer.android.com/studio), only for the Android tools
4. An Android phone with **USB debugging** turned on. SMS reading must be tested on a real phone.

**Check that it works.** Run this in the VS Code terminal. Fix anything marked with a red cross.

```bash
flutter doctor
```

**Create the app** inside this folder:

```bash
flutter create --org com.shabbirashab --platforms android --project-name takzo app
cd app
flutter run
```

**Using an AI assistant in VS Code?** Open this whole folder, then paste:

> Read AGENTS.md and REQUIREMENTS.md. Then build Phase 1 only. Match the pictures in design/screens/light.

When Phase 1 works on your phone, ask for Phase 2, and so on.

---

## 2. What is in this folder

```text
takzo-build-pack/
├── REQUIREMENTS.md              this file
├── AGENTS.md                    short rules for an AI coding assistant
├── design/
│   ├── screens/light/           picture of every screen (780 × 1688)
│   ├── screens/dark/            dark mode
│   ├── screens/black/           full black mode
│   ├── source/                  design code: exact sizes, colours, icons, timings
│   └── tokens.json              all colours, text sizes and corners
├── assets/
│   ├── banks.json               61 banks and 11 wallets: name, type, logo, SMS sender hints
│   ├── logos/                   71 logos on white, 480 × 270
│   ├── icons/                   8 app icons (SVG and 1024 px PNG) and icons.json
│   ├── illustrations/           family on the rickshaw, for the loading page
│   └── fonts/                   Anek Bangla, 4 weights, with its licence
└── reference/
    ├── sms_parser.js            working SMS and voice text reader, to convert to Dart
    └── sms_fixtures.json        made-up messages with the correct answers, for tests
```

The files in `design/source` are for **reading**, not running. Open one to find an exact size, colour, icon shape or animation time.

---

## 3. Rules that must never be broken

1. **Never save CVV, PIN, OTP or internet banking passwords.** No field for them anywhere.
2. **An SMS with an OTP or verification code is dropped immediately.** Not saved, not logged, not shown.
3. **Only bank and wallet SMS are read.** Everything else is skipped and never stored.
4. **All data stays on the phone.** No server, no analytics, no ads.
5. **The database is encrypted.** Its key is in Android Keystore.
6. **The card vault needs a fingerprint** (or the phone's screen lock) every time. It closes itself after 30 seconds, and when the app goes to the background.
7. **No screenshots** of the vault pages (`FLAG_SECURE`).
8. **A copied card number is cleared from the clipboard after 30 seconds**, and marked as sensitive.
9. **The app never guesses about money.** If it is not sure, it asks on the Please check screen.
10. **Moving your own money is not spending.** ATM cash, bank to wallet, and card bill payments are transfers.

---

## 4. Find any screen

Pictures are in `design/screens/light/`. Dark and black versions have the same file name in their own folder. The name in **Source** is the file in `design/source/`.

| No. | Screen | Picture | Source | Opens from |
|---|---|---|---|---|
| 01 | Loading | [01-loading.png](design/screens/light/01-loading.png) | Splash | App start |
| 02 | Welcome | [02-welcome.png](design/screens/light/02-welcome.png) | Welcome | First start only |
| 03 | Choose accounts | [03-choose-accounts.png](design/screens/light/03-choose-accounts.png) | Setup | Welcome, Accounts +, Settings |
| 03b | Choose accounts, wallets | [03b-choose-accounts-wallets.png](design/screens/light/03b-choose-accounts-wallets.png) | Setup | Tap Wallets |
| 04 | Allow SMS | [04-allow-sms.png](design/screens/light/04-allow-sms.png) | AllowSms | Choose accounts |
| 05 | **Today** | [05-today.png](design/screens/light/05-today.png) | Main | Bottom menu |
| 06 | Today in Bangla | [06-today-bangla.png](design/screens/light/06-today-bangla.png) | TodayBangla | Language is Bangla |
| 07 | Add by voice | [07-add-by-voice.png](design/screens/light/07-add-by-voice.png) | Voice | + button |
| 08 | Add by typing | [08-add-by-typing.png](design/screens/light/08-add-by-typing.png) | TypeIn | Keyboard button on Voice |
| 09 | Please check | [09-please-check.png](design/screens/light/09-please-check.png) | Check | Yellow card on Today |
| 10 | All entries | [10-all-entries.png](design/screens/light/10-all-entries.png) | Entries | Reports |
| 11 | Expense details | [11-expense-details.png](design/screens/light/11-expense-details.png) | Entry | Tap any entry |
| 12 | **Reports**, week | [12-reports.png](design/screens/light/12-reports.png) | Reports | Bottom menu |
| 12b | Reports, one day tapped | [12b-reports-one-day-tapped.png](design/screens/light/12b-reports-one-day-tapped.png) | Reports | Tap a bar |
| 12c | Reports, month | [12c-reports-month.png](design/screens/light/12c-reports-month.png) | Reports | Tap Month |
| 13 | PDF report | [13-pdf-report.png](design/screens/light/13-pdf-report.png) | PdfReport | PDF button on Reports |
| 14 | **Accounts** | [14-accounts.png](design/screens/light/14-accounts.png) | Accounts | Bottom menu |
| 15 | **Goals** | [15-goals.png](design/screens/light/15-goals.png) | Goals | Bottom menu |
| 16 | Goal plan | [16-goal-plan.png](design/screens/light/16-goal-plan.png) | GoalPlan | Tap a goal |
| 17 | New goal | [17-new-goal.png](design/screens/light/17-new-goal.png) | NewGoal | New goal button |
| 18 | Vault locked | [18-vault-locked.png](design/screens/light/18-vault-locked.png) | VaultLock | Accounts, shield on Today |
| 19 | My cards | [19-my-cards.png](design/screens/light/19-my-cards.png) | Vault | After fingerprint |
| 19b | My cards, second card | [19b-my-cards-second-card.png](design/screens/light/19b-my-cards-second-card.png) | Vault | Tap Next card |
| 20 | Settings | [20-settings.png](design/screens/light/20-settings.png) | Settings | Sliders button on Today |
| 21 | App colours | [21-app-colours.png](design/screens/light/21-app-colours.png) | Theme | Settings |
| 22 | Change app icon | [22-change-app-icon.png](design/screens/light/22-change-app-icon.png) | IconPick | Settings |
| 23 | App update | [23-app-update.png](design/screens/light/23-app-update.png) | Update | Settings, notification |
| 23b | App update, downloading | [23b-app-update-downloading.png](design/screens/light/23b-app-update-downloading.png) | Update | Tap Update now |
| 23c | App update, done | [23c-app-update-done.png](design/screens/light/23c-app-update-done.png) | Update | After installing |
| 24 | Update notification | [24-update-notification.png](design/screens/light/24-update-notification.png) | UpdateNote | Phone lock screen |
| 25 | App icon on home screen | [25-app-icon-on-home-screen.png](design/screens/light/25-app-icon-on-home-screen.png) | AppIcon | Reference only |

**No separate dark picture:** Loading, Welcome, Voice, Vault locked and My cards look the same in every mode.

**How the screens connect**

```mermaid
flowchart LR
  L[Loading] --> W[Welcome] --> S[Choose accounts] --> A[Allow SMS] --> T[Today]
  L -->|next time| T
  T --> V[Voice] --> T
  V --> K[Typing] --> T
  T --> C[Please check]
  T --> G[Settings]
  R[Reports] --> P[PDF report]
  R --> E[All entries] --> D[Expense details]
  AC[Accounts] --> VL[Vault locked] --> VC[My cards]
  GO[Goals] --> GP[Goal plan]
  GO --> NG[New goal]
  G --> AP[App colours]
  G --> IC[App icon]
  G --> UP[App update]
```

Bottom menu, on every main page: **Today · Reports · + · Accounts · Goals**.

---

## 5. Design system

Full list: `design/tokens.json`.

### Colours for each section

Each section has its own colour. The bottom menu icon uses the same colour.

| Section | Main | Dark | Lighter button |
|---|---|---|---|
| Today, first start, adding | `#5B2BC9` purple | `#421C99` | `#7143DC` |
| Reports, PDF | `#0B6B50` green | `#064A37` | `#18795B` |
| Accounts | `#B0145A` pink | `#7D0B3E` | `#C92F73` |
| Goals | `#C2410C` orange | `#8A2C06` | `#D4541F` |
| Settings | `#1B2033` black | `#0A0D18` | `#363E5C` |
| Yellow, used everywhere | `#FFD23F` | | |
| Mint, for good news | `#7CF2B4` | | |

### Colours for categories

These stay the same in every theme and mode.

| Category | বাংলা | Solid | Icon tile | Icon |
|---|---|---|---|---|
| Groceries | বাজার | `#1B6FBF` | `#E3F1FF` | `#0B5394` |
| Food | খাবার | `#C9500F` | `#FFE9DC` | `#A33C06` |
| Transport | যাতায়াত | `#0B7A5E` | `#FFF3C9` | `#7A5600` |
| Bills | বিল | `#6B47D1` | `#ECE7FF` | `#4B35A8` |
| Shopping | কেনাকাটা | `#C42873` | `#FFE3EE` | `#A3195B` |
| Health | স্বাস্থ্য | `#A61B1B` | `#FFE3E3` | `#A61B1B` |
| Family | পরিবার | `#0B5F52` | `#DDF5F0` | `#0B5F52` |
| Other | অন্যান্য | `#3B4560` | `#EDF0F7` | `#3B4560` |

### Light, dark and black

| | Light | Dark | Black |
|---|---|---|---|
| Page | `#FFFFFF` | `#0B1020` | `#000000` |
| Sheet and bottom menu | `#FFFFFF` | `#161D33` | `#0D0D0F` |
| Raised box, button | `#F3F5FA` | `#1F2945` | `#1A1A1E` |
| Selected | `#FFFFFF` | `#3A4770` | `#3D3D45` |
| Line | `#D9DFEC` | `#2C3859` | `#2B2B30` |
| Text | `#0E1630` | `#F2F5FF` | `#FFFFFF` |
| Small text | `#5A6379` | `#A9B4D0` | `#B6B6BE` |

In black mode the coloured top of Today, Reports and Accounts is also black. Logos always sit on a white tile.

### Text

- Font: **Anek Bangla** for both languages. Files are in `assets/fonts`.
- Sizes: hero number 92, big amount 46, page title 24, section title 18, body 17, small 15, smallest 14.
- Weights: 700 for amounts and titles, 600 for names, 400 for small text.
- Money format: `Tk 1,20,500` (`en_IN` grouping). In Bangla: `৳১,২০,৫০০`.

### Shapes and sizes

- Designed at 390 × 844. It must work from 360 to 430 wide.
- Side padding 20. White sheet has 28 px top corners. Big card 30, card 22, button 18, icon tile 14.
- Main button 56 high. Every touch target is at least 44 × 44.
- Icons: 24 px outline, 2 px line, round ends. The exact shapes are in `design/source`.

### Movement

| Where | What moves | Time |
|---|---|---|
| Loading | Sun rises, rickshaw rides in, wheels and legs turn, expenses fly into the phone | About 6 seconds the first time, 1 second after that |
| Today | Notes fly out of the wallet and coins drop when you spend. Tap the wallet to replay. | About 5 seconds |
| Reports | Bar pieces grow one after another | 0.5 s each |
| Goals | The phone fills with a yellow wave | 0.9 s |
| My cards | Next card slides out and goes behind | 0.45 s |
| Voice | Wave moves with your voice | Live |

Turn all of it off when the phone's **Remove animations** setting is on, and show the final picture.

### Words

- Short and friendly. Say "You are fine", not "Within budget".
- Every main title has its Bangla beside it in smaller, lighter text.

---

## 6. What each screen does

### Loading (01)
- Family on a rickshaw. Four-colour loading line with: Opening your lock → Reading new SMS → Adding up today → Ready.
- Do the real work behind it: open the database and read SMS that arrived while the app was closed.
- Go on as soon as it is ready. Never make the user wait for the animation after the first time.

### Welcome (02) and Choose accounts (03)
- Show all entries in `assets/banks.json`. Search by name or short name ("nrbc", "ific"). Filters: All, Wallets, Banks, Islamic.
- No logo? Show the coloured letters from `badgeColor` and `letters`.
- At least one account, or skip and use Cash only.

### Allow SMS (04)
- Explain first, then ask for the permission. **Not now, I will type** must work fully.
- If allowed, offer to read the last 30 days.

### Today (05, 06)
- Big number: **left to spend today** = daily limit − spent today.
- Wallet picture: one note for every full Tk 200 left (up to 7), one coin for about every Tk 20 of the rest.
- Status label:

| Label | বাংলা | When |
|---|---|---|
| Green, You are fine | ঠিক আছে | More than 30% of the limit is left |
| Yellow, Spend carefully | সাবধানে খরচ করুন | 30% or less is left |
| Red, Over your limit | সীমা পার হয়ে গেছে | Spent more than the limit |

- Yellow card: how many messages to check. Hide it at zero.
- List of today's entries with category icon, name, time, account and how it was added.
- Empty day: "No spending yet today", with the tiger.

### Add by voice (07)
- See section 8. Nothing is saved until the user taps Save.

### Add by typing (08)
- Spent, Received or Moved. Number pad, 8 categories, account, Save.
- Three taps for a normal expense: amount, category, Save. Remember the last account used.

### Please check (09)
- One card for each unsure message, with quick answers.
- Money sent: Family, Shopping, I lent it, My own account. Money received: Salary, Paid back to me, Gift, My own account.
- Remember the answer and use it for the same person or shop next time. Allow Undo.

### All entries (10) and Expense details (11)
- Search by shop, amount or bank. Filters: All, Spent, Received, Moved. Grouped by day with a total.
- Details: amount, category, time, account, how it was added, and the original SMS text.
- Edit, **Not an expense**, and Delete with Undo.

### Reports (12)
- Day, Week, Month. Each bar is split into category colours.
- Tap a bar: other bars fade, and the total and list show only that day. Tap again to go back.
- List of categories with icon, English and Bangla name, share, amount and bar.
- Green label compares with the period before ("8% less").

### PDF report (13)
- Weekly or monthly, with a preview. **Add every expense** puts the full list after the summary.
- Share or save. **Make it automatically**: every Saturday morning, or on the 1st of the month.
- Contents: name, dates, total, average for each day, highest day or amount saved, chart, categories, total.
- Never print full card or account numbers.
- **Test Bangla joined letters early.** If the `pdf` package breaks them, draw the page as an image and put that in the PDF.

### Accounts (14)
- **Your own money** = banks + wallets + cash. Credit cards are not included.
- Each row: logo, name, last 4 digits, last update, balance.
- Credit card box: how much you owe, and how much of the limit is left.

### Goals (15), Goal plan (16), New goal (17)
- Days left = see section 9. The phone picture fills by the saved percent.
- **Add Tk 1,000** moves money to the goal.
- Goals run one after another. The second starts when the first is finished.
- Goal plan: a slider for "spend less each day" shows the new date straight away.
- If saving is zero or less, show: "You are not saving yet. Try spending Tk 100 less each day."

### Card vault (18, 19)
- Save: bank, card type, network, card number, name, expiry, bill date, pay-before date, limit, helpline.
- The number is hidden except the last 4. **Show number** reveals it, **Copy number** copies it safely.
- Always show: "CVV, PIN and OTP are never kept here."

### Settings (20)
- Daily limit, language, look (Light, Dark, Black, and Auto to follow the phone), App colours, App icon.
- Read bank SMS, read bank email, nightly summary at 10:00 PM.
- Banks and wallets, Save a locked backup, App update.

### App colours (21)
- 5 ready themes: Colourful, Ocean, Sunset, Forest, Night.
- Or your own colour for each section, with a colour slider and a light-to-dark slider. One switch for the same colour everywhere.
- White text must stay readable: contrast of at least 4.5 to 1. The working formula is the `mix()` function in `design/source/Theme.html`.

### Change app icon (22)
- 8 pictures × 7 backgrounds = 56 icons. Default: tiger on purple. See `assets/icons/icons.json`.
- **My own photo** adds a home screen shortcut, because Android does not allow a photo as the real app icon.

### App update (23, 24)
- See section 13.

---

## 7. How SMS reading works

```text
SMS arrives → Kotlin receiver → is the sender or text a known bank? → drop OTP
→ read amount, type, account, shop, time, balance → same payment twice? → save → screens update
```

`reference/sms_parser.js` already does this and is the behaviour to copy. Convert it to Dart and run every example in `reference/sms_fixtures.json`.

### Order of checks

1. Bangla digits become English digits.
2. Has an OTP or verification code → **drop**.
3. Foreign currency before any taka amount → **ask**.
4. No taka amount → **ignore**.
5. Find the bank from the sender name first, then from the text.
6. Decide the type with this table. The first match wins.

| Words in the SMS | Type | Example result |
|---|---|---|
| refund, reversed | Money in, ask | Refund |
| received deposit, add money (wallet) | **Transfer** | Bank → bKash |
| cash out, withdraw | **Transfer** | Bank → Cash |
| cash in | **Transfer** | Cash → wallet |
| recharge | Spent, Bills | Mobile recharge |
| bill paid | Spent, Bills | DESCO |
| send money | Spent, **ask** | To 017••••••11 |
| card bill, payment received on card | **Transfer** | Credit card bill |
| transacted, purchase, POS, payment | Spent | SHWAPNO → Groceries |
| received, credited, deposit | Money in, **ask** | Salary? |
| debited, transferred | Transfer if a wallet is named, else ask | Bank → bKash |

7. Fees are added to spending, as a separate small amount.
8. If a balance is in the message, update that account.

### Same payment twice
One payment can give two SMS, one from the bank and one from bKash. Treat them as one when the transaction ID is the same, or when the amount is the same within 15 minutes and the accounts match. If only the voice or typed entry matches, ask the user.

### Choosing the category
1. What the user chose last time for this shop
2. Words in the shop name (list in `sms_parser.js`)
3. Otherwise **Other**

The parser also uses `people`, `education`, `salary`, `received` and `refund`. In the app, `people` and `education` go to **Other** until the user picks, and the last three are money-in types.

### Banks that need real examples
Rules are built from message patterns for bKash, BRAC Bank and Prime Bank. The sender hints in `banks.json` are a starting point and are **not checked** with real messages for most banks. For every new bank:

1. Collect 3 to 5 real SMS: spent, received, ATM, card.
2. Replace names, numbers, balances and IDs with made-up ones.
3. Add them to `sms_fixtures.json` with the right answer, then fix the rules until the test passes.

If a message from a chosen bank cannot be read, show it on Please check. Never lose it silently.

### Email (last phase)
- Gmail API, read-only, on the phone. Search only for bank senders. Use it for card statements and receipts.
- Known problem: a Google project left in "Testing" asks you to sign in again about every 7 days. Check Google's current rule before building this.

---

## 8. How voice works

1. The phone's own speech recognition turns speech into text. Main language: `bn_BD` or `en_US`, set by the app language. The app does not save the sound.
2. Split at commas, "আর", "and", or a new amount.
3. Read numbers: `80`, `৮০`, `আশি`, `eighty`, `দেড়শ`, `দুই হাজার`.
4. Find the category, account and date with the same word lists as SMS.
5. No account said → **Cash**. No date said → **today**. Understand "গতকাল" and "yesterday".
6. Show what was heard. Tap a line to change it. Then Save.

| You say | Result |
|---|---|
| রিকশা ৮০ টাকা, lunch 250 bKash | Transport 80, Cash · Food 250, bKash |
| গতকাল বাজার ১,২০০ | Groceries 1,200, yesterday |
| salary 45,000 received | Money in, 45,000 |

`sms_parser.js` handles digits. **Number words in Bangla and English still have to be added.**

On some phones Bangla speech needs the internet, and the phone's speech service may process the sound. Tell the user this once.

---

## 9. Money rules

| Item | Rule |
|---|---|
| Spent | Sum of expenses + fees. Transfers are never counted. |
| Credit card | Counted on the day you buy. Paying the card bill is a transfer. |
| Left today | Daily limit − spent today |
| Saved this month | Money in − spent |
| Saving a day | Saved this month ÷ days passed, rounded down to the nearest 50 |
| Days for a goal | (price − already saved) ÷ saving a day, rounded up |
| Date for a goal | Today + days |
| Week | Last 7 days including today |
| Amounts in code | Whole **paisa** as integers. Never `double`. |
| Time | Asia/Dhaka |

**First month:** with fewer than 7 days of data, say "I need a few more days to know" and do not show a date.

**Check with the sample data:** money in 45,000, spent 28,460, so saved 16,540. After 22 days that is about 750 a day. A phone at 60,000 with 15,000 saved needs 45,000 more, so **60 days**.

---

## 10. Database

Drift tables. All amounts are integers in paisa.

| Table | Main fields |
|---|---|
| `accounts` | id, bankId (from banks.json) or `cash`, kind (bank, wallet, cash, credit), last4, balance, balanceAt, creditLimit, archived |
| `entries` | id, kind (expense, income, transfer), amount, fee, accountId, toAccountId, category, title, happenedAt, source (sms, voice, typed, email), trxId, needsCheck, rawText, note, createdAt |
| `merchant_rules` | id, matchText, category, kind, timesUsed |
| `goals` | id, name, type, price, saved, position, finishedAt |
| `goal_deposits` | id, goalId, amount, at |
| `cards` | id, bankId, type, network, last4, nameOnCard, expiry, billDay, payDay, limit, helpline, secretRef |
| `sms_seen` | hash of sender + time + text, handledAt |

- The full card number is **not** in this table. It is in `flutter_secure_storage` under `secretRef`.
- `rawText` is kept so the user can see where an entry came from. Mask long numbers before saving.
- Indexes on `happenedAt`, `category`, `accountId` and `trxId`.
- Every change to a table needs a Drift migration and a test. An update must never lose data.

**Settings** (`shared_preferences`): dailyLimit, language, look, sectionColours, iconId, iconBackground, smsOn, emailOn, nightlyOn, autoPdf, updateMode.

**Backup:** one file, encrypted with a password the user chooses (AES-GCM, key from Argon2id). It has all tables. Card numbers are included only if the user turns that on. Say clearly: if you forget the password, nobody can open it.

---

## 11. App structure and packages

```text
app/lib/
├── main.dart
├── app/            router, theme, tokens
├── core/           money, dates, language, encryption
├── data/           drift database, repositories
├── sms/            parser, rules, duplicate check
├── voice/          number words, sentence reader
├── features/
│   ├── start/      loading, welcome, choose accounts, allow sms
│   ├── today/      ├── add/        ├── check/
│   ├── entries/    ├── reports/    ├── pdf/
│   ├── accounts/   ├── goals/      ├── vault/
│   └── settings/   colours, icon, update, backup
└── widgets/        shared buttons, tiles, bottom menu, tiger
app/android/app/src/main/kotlin/   SMS receiver, icon switch, installer
```

| Need | Package |
|---|---|
| State | `flutter_riverpod` |
| Screens and links | `go_router` |
| Database | `drift`, with an encrypted SQLite build |
| Secrets | `flutter_secure_storage` |
| Fingerprint | `local_auth` |
| Small settings | `shared_preferences` |
| Voice | `speech_to_text` |
| PDF | `pdf`, `printing`, `share_plus` |
| Notifications | `flutter_local_notifications` |
| Work in the background | `workmanager` |
| Pictures | `flutter_svg` |
| Language and dates | `intl`, `flutter_localizations` |
| Email, last phase | `google_sign_in`, `googleapis` |
| Small updates | Shorebird |

Use the newest stable version of each, and check that it is still maintained. Draw the report bars, the wallet and the filling phone with `CustomPainter`, not a chart package, so they match the design.

**State rule:** screens watch Drift streams through Riverpod. When an entry is saved, Today, Reports, Accounts and Goals update by themselves. No screen keeps its own copy of the totals.

---

## 12. Android details

| Permission | Why |
|---|---|
| `RECEIVE_SMS` | Read a new bank SMS when it arrives |
| `READ_SMS` | Read the last 30 days, and any missed messages |
| `RECORD_AUDIO` | Voice |
| `POST_NOTIFICATIONS` | Nightly summary, update notice |
| `USE_BIOMETRIC` | Vault |
| `INTERNET` | Updates, email |
| `REQUEST_INSTALL_PACKAGES`, `UPDATE_PACKAGES_WITHOUT_USER_ACTION` | Install big updates |

- **SMS receiver:** declared in the manifest, so it works when the app is closed. Keep it short: save the message to a queue, then let a worker read it.
- **SMS permission is blocked at first** for apps installed from a file on newer phones. The user must open App info → ⋮ → **Allow restricted settings**, then allow SMS. Show this as a help page with pictures.
- **Xiaomi, Oppo, Vivo, Realme:** may stop background work. Add a help page for auto-start and battery settings. When the app opens, always read missed messages.
- **App icon change:** one `activity-alias` for each of the 56 icons. Turn on the new one, then turn off the old one. Generate them with a script, not by hand. Keep the picture inside the safe middle area, because phones cut icons into circles.
- **Signing key:** make one release key and keep two safe copies. If it is lost, the app cannot be updated and must be installed again.
- iPhone does not let apps read SMS. An iPhone version could only use typing, voice and email.

---

## 13. Updates without the Play Store

| Type | What it can change | How | User does |
|---|---|---|---|
| **Small** | Dart code: screens, colours, text, fixes | Shorebird patch | Nothing. It is there at the next start. |
| **Big** | Kotlin, permissions, new pictures, fonts, icons | New APK | Taps Update |

**Big update steps**

1. Put the APK and a small `version.json` on a private or public web address (for example, GitHub Releases):
   ```json
   { "version": "1.2.0", "build": 12, "sizeMb": 18, "sha256": "…", "url": "https://…/takzo-1.2.0.apk",
     "news": { "en": ["Full black mode"], "bn": ["পুরো কালো মোড"] } }
   ```
2. The app checks once a day. **Update by itself** downloads on Wi-Fi only.
3. Check the SHA-256 and that the signing key is the same. If either is wrong, delete the file and stop.
4. Make a backup of the database, then install with `PackageInstaller`.
5. On Android 12 and newer an app that updates itself can skip the question if it meets Android's conditions. Otherwise Android asks the user. Handle both.

**Google's new rule for apps outside the Play Store.** Checks on who made an app started in 4 countries on 30 September 2026 and are planned worldwide from 2027. A free **limited distribution account** is meant for personal apps on a small number of phones. Register before you depend on the app, and check the current rule first: <https://developer.android.com/developer-verification>

---

## 14. Build plan, step by step

Finish and test one phase before starting the next.

### Phase 1: the base
- [ ] Project, folders, fonts, `tokens.json` as a Flutter theme (light, dark, black)
- [ ] Encrypted Drift database with all tables
- [ ] Bottom menu, Today, Add by typing, All entries, Expense details
- [ ] Welcome and Choose accounts with real logos

**Done when:** you add Rickshaw 80 in three taps, and Today, the wallet and All entries show it at once. Close and open the app, and it is still there.

### Phase 2: SMS
- [ ] Dart version of `sms_parser.js`, passing every fixture
- [ ] Kotlin receiver, Allow SMS page, read the last 30 days
- [ ] Please check, remembered answers, same payment twice

**Done when:** a real bKash payment appears on Today within a few seconds with the app closed. An OTP leaves no trace. An ATM withdrawal does not count as spending.

### Phase 3: reports and goals
- [ ] Reports with colour bars, tap a day, compare with before
- [ ] Goals, Goal plan, New goal
- [ ] Accounts with balances

**Done when:** the sample data gives the same numbers as the pictures, and the phone goal says 60 days.

### Phase 4: voice, vault, PDF
- [ ] Voice with Bangla and English number words
- [ ] Card vault with fingerprint
- [ ] PDF weekly and monthly, share and save

**Done when:** "রিকশা ৮০ টাকা, lunch 250 bKash" gives two correct entries. The vault closes after 30 seconds. The PDF shows Bangla correctly.

### Phase 5: make it yours
- [ ] App colours, 56 app icons, loading animation, wallet animation
- [ ] Bangla everywhere, nightly summary, locked backup and restore

**Done when:** a backup from one phone opens on another with the same totals.

### Phase 6: updates and email
- [ ] Shorebird, big update page and notification
- [ ] Gmail reading

**Done when:** you change one colour, send a small update, and see it on the phone without installing anything.

---

## 15. Tests

**Automatic**
- Every message in `sms_fixtures.json`, plus one for each new bank rule
- Money rules in section 9, using the sample data
- Same payment twice, OTP dropped, transfers not counted
- Database update from each old version without losing data
- Backup, then restore, gives the same totals

**By hand, on a real phone**
- [ ] App closed, restarted phone, no internet
- [ ] Two SMS at the same moment, and a long SMS in parts
- [ ] Largest text size in phone settings
- [ ] 360 wide phone and 430 wide phone
- [ ] Bangla on every screen, no cut words
- [ ] Light, dark and black
- [ ] Permission refused, then allowed later
- [ ] Remove animations turned on

---

## 16. Feature ideas for later

None of these are in version 1. Sorted by how useful they are for the work they need.

| | Idea | বাংলা | Why it is good | Work |
|---|---|---|---|---|
| ⭐ | **Dhar khata**: who owes you, whom you owe | ধার খাতা | Very common here. "I lent it" on Please check already starts it. | Small |
| ⭐ | **Card bill reminder**, 3 days before the last date | কার্ডের বিল | Saves late fees. The vault already has the dates. | Small |
| ⭐ | **Fee counter**: cash out and send money charges this month | চার্জের হিসাব | Shows money lost to fees, and how to lose less | Small |
| ⭐ | **Home screen widget**: left today, and a mic button | হোম উইজেট | Add an expense without opening the app | Medium |
| ⭐ | **Tiger helper**: happy, worried, sleeping, celebrating | বাঘ বন্ধু | Makes checking money fun | Medium |
| ⭐ | **Bills that repeat**: rent, internet, Netflix, DPS | নিয়মিত বিল | Warns you before the money goes | Medium |
| | **Salary day plan**: bills first, then saving, then daily limit | বেতনের প্ল্যান | Sets a daily limit you can really keep | Medium |
| | **Eid and Ramadan budget** | ঈদ বাজেট | Spending is different in those months | Small |
| | **Strange payment alert**: much bigger than normal, or at night | সন্দেহজনক খরচ | Helps you notice card misuse early | Medium |
| | **Bazar list with prices** | বাজারের লিস্ট | See how the price of rice or oil changed | Medium |
| | **DPS, FDR and Sanchayapatra tracker** | সঞ্চয়পত্র | All savings in one place, with end dates | Medium |
| | **Receipt photo**, read on the phone | রসিদের ছবি | For shops that send no SMS | Large |
| | **Zakat helper** | যাকাত | Adds up savings once a year. The rules must be checked with a scholar. | Medium |
| | **Family mode**: two phones, one budget | পরিবার | Needs a server or shared file | Large |
| | **Year story**: your year in 8 cards | বছরের গল্প | Fun to look back on | Medium |
| | **No-spend day streak** | খরচহীন দিন | A small game that helps saving | Small |
| | **AI question box**: "why did I spend more?" | প্রশ্ন করুন | Needs internet, costs money, sends data out. Keep it off by default. | Large |

**Best first three:** Dhar khata, card bill reminder and fee counter. They are small, and the app already has the data.

### Requirements for the first five additions

These are planned features, not part of version 1. Build the first three before the last two. Keep all records on the phone in the encrypted database, support English and Bangla, and use the existing Settings, notifications, money, and account patterns.

1. **Dhar khata (loans and IOUs)**
   - Record whether money was lent or borrowed, the person's name, amount, date, optional note, and optional due date.
   - Record partial or full repayments and show the remaining balance and whether the debt is settled.
   - Let the user create a loan from a matching Please check item, but ask them to confirm the person and details. Never count lending or repayment as ordinary spending or income.

2. **Card bill reminders**
   - Let the user set a credit card payment due date and reminder timing, defaulting to three days before the due date.
   - Send a local notification and allow the user to mark the bill paid or snooze the reminder.
   - Do not store CVV, PIN, OTP, or online banking credentials. Use only card and due-date details already permitted for the vault.

3. **Fee counter**
   - Show monthly totals for fees charged by bKash, Nagad, and supported banks, with a breakdown by provider and fee type when known.
   - Count fees only when they are explicitly present in a parsed message or entered by the user; do not estimate missing fees.
   - Keep fees separate from the transferred amount so transfers are not misreported as spending.

4. **Recurring bills**
   - Let the user define a bill name, amount, frequency, next due date, category, and optional account.
   - Show upcoming bills and send an optional local reminder before the due date.
   - Ask for confirmation before creating an expense entry; do not silently record a payment or assume a bill was paid.

5. **Salary day plan**
   - Let the user set an expected salary amount and pay date, then allocate amounts to bills, savings, and other planned needs.
   - Show the remaining unallocated amount and a daily spending guide for the days until the next salary date.
   - Treat the guide as a planning estimate only. Never create transactions automatically or change balances based on the plan.

---

## 17. Still to decide

Until you decide, build what is in the last column.

| Question | Build this for now |
|---|---|
| Goal card: phone fills, circle or puzzle? | Phone fills (as in the picture) |
| App icon: which of the 8? | Tiger on purple |
| Today: keep the wallet and coins? | Yes |
| PDF language: English, Bangla or both? | Same as the app language |
| Is the Prime card credit or debit? | Credit |
| Logos for Probashi Kallyan and Sammilito Islami Bank | Coloured letters. Sammilito is not in the list yet. |
| Are the 5 banks merging into Sammilito still needed? | Keep them, because people may still have those cards |

### Notes
- The app was called "Hisab" until 23 December 2026. If you see that name anywhere, change it to Takzo.
- In Bangla write **ট্যাকজো**, not টাকজো, because টাক also means a bald head.
- Names, amounts and card numbers in the pictures are samples. "Shabbir Ashab" is the real user name, so the app must take it from a setting, not from code.
- Bank logos belong to the banks. That is usually low risk for personal use. Check each bank's rules before sharing the app with others.
- Anek Bangla is free to use under the SIL Open Font License. The licence file is beside the fonts.
