# Spendly

**A fast, offline-first personal expense tracker for iOS & Android.** Log an expense in
seconds — from the app, a Home Screen widget, or the iOS Lock Screen — see where your money
goes through charts and reports, stay inside per-month budgets, group spending by event, and
own a full versioned backup so your data is never truly lost.

Single codebase (Flutter), no account, no server. Money is stored as integer minor units
(paise) — never float. Currency is INR (₹) with device-locale formatting.

> **Status:** every feature below is built; the phone app and widgets were redesigned in
> December 2026. Drift schema v24, backup format v11, over 700 passing tests. Beta &
> hardening (Sprint 8) and store submission (Sprint 9) are not started. See
> [PROGRESS.md](PROGRESS.md) for the full log and locked decisions.

---

## Features

- **Add expense** — number pad (no OS keyboard), two rows of categories with the rest behind
  "More", last-used category preselected, backdate up to 2 years, optional note, event,
  account, repeat and receipt photo.
- **Home** — budget ring with what's left to spend, tiles for today, daily allowance,
  payments to confirm and total balance (hidden until tapped), six-month bars, and where the
  money went.
- **All Transactions** — a bar per day, then full history grouped by day; search, month
  steps, custom date range, multi-select category filter, lazy paging, swipe-to-delete.
- **Categories** — 18 defaults out of the box, as tiles that show how much of each budget has
  gone; press and hold a tile to drag it into a new order. Create/rename/recolor with 50
  drawn icons and 18 colours (or any custom one), two rows shown and the rest behind "More".
  Archive (never lose referenced expenses) with a dedicated Archived Categories screen.
- **Budgets** — per-month overall and per-category budgets, carry-forward from the previous
  month, over-allocation warning, 80%/100% threshold notifications, and a per-category
  "ignore in totals" toggle for fixed costs (rent, EMI) — excluded from daily totals, budget
  math, top categories, and top expenses, while still tracked on its own budget card and
  still visible in All Transactions and exports.
- **Events (Tags)** — group any expenses into an event (a trip, a hospital stay, a wedding, a
  renovation) independent of category, with its own drawn icon, colour, dates and optional
  spending limit, money that came back (insurance, refunds), and a per-event report with
  Excel/PDF export. An event can collect everything added on its days by itself; that starts
  switched on for trips only.
- **Reports** — auto-generated end-of-month report (scheduled local notification), on-demand
  custom-range reports, top-5 expenses, previous-period comparison, daily average; export as
  a PDF summary or an Excel workbook (Summary + Transactions sheets) and share via the OS
  share sheet. The Transactions sheet carries every attribute an expense can have: date,
  category, note, amount, event, account, payment method, recurring frequency, whether a
  receipt is attached, and the foreign-currency amount for an event expense paid abroad.
- **Monthly Recap** — a finished month told in up to three full-screen slides (what you
  spent against the budget, where most of it went, what you kept of your income), auto-shown
  once per new month on app launch/resume (skipped on fresh installs with no prior-month
  expenses; gated by a persisted last-shown-month flag). Also reachable any time from
  Profile.
- **Recurring expenses and income** — mark any expense, or any income entry (schema
  v21), daily/weekly/monthly with an optional end date; the app reminds on the due date
  and the user confirms, never auto-logs (FR-7). Occurrences missed while the app was
  closed are all recovered, each confirmed or skipped on its own, and a month-end series
  stays pinned to its day instead of drifting onto the 28th after February. A combined
  "payments to confirm" card appears on Home only when something (either kind) is due;
  "Recurring" in Profile shows the next two weeks, what is waiting for you, and every
  scheduled payment and income in one place. Confirming an expense is one silent tap; confirming income
  always opens the entry prefilled for review — salary or a meal-card reload can vary,
  so the amount, date, account and note are all still editable before saving, and saving
  both logs the entry and advances the schedule together. The recurring-income
  notification carries an "Add" action button (Android + iOS) that jumps straight into
  that same prefilled sheet without opening the app to a list first — the app's first
  notification with an action button, everywhere else is tap-to-open only.
- **Receipt photos** — attach a photo (camera or library) to any expense from Quick Add;
  view, replace, or remove it any time. Stored in its own table, separate from the
  expense row itself, so browsing transactions never has to load photo bytes it isn't
  showing. Travels in full-fidelity backups; a device restoring a backup gets every
  attached photo back, correctly matched to its own expense.
- **Accounts** — track cash, bank, card and wallet balances under a heading for each type (more
  than five in one fold behind "Show more"); pick which account an expense was paid from in Quick Add, or let it default — one
  account can be marked the default (the first one you add becomes it automatically),
  prefilled on every fresh expense and still changeable per-entry. Tap an account under
  Profile for this month's transaction history and total spent by default, with a
  top-right toggle to switch to the full calendar year. Opening balance is a one-time
  starting point set at account creation (editable any time) that carries forward
  forever — it never resets on its own. Never hard-deleted —
  archived like categories/tags, so history and exports stay intact (archiving the default
  account clears the flag rather than silently picking a replacement). The free-text
  `paymentMethod` field expenses already carried is migrated into real accounts
  automatically on upgrade, preserved either way. Each account has a "count toward net
  worth total" switch (schema v18, default on) that only affects the home screen's
  "Balance across accounts" figure — lets a car loan or a credit card's running debt be
  left out of that one number without changing anything else about the account (its own
  balance, its transaction history, exports — all identical either way). An account can
  also be marked a liability (schema v19) — a loan, a credit card's running debt — via a
  switch in its edit sheet; the opening balance field still takes a plain positive amount
  (e.g. "10,00,000"), stored as negative under the hood so the running balance reads as
  debt from day one and every later expense/income/transfer against it works exactly as it
  does for any other account. A liability account still in debt shows "You owe ₹X" on its
  detail screen instead of "Balance ₹X", in red; paid off or overpaid, it reads like any
  other account's balance again. Beyond the four built-in types, an account can pick
  "Custom" (schema v20) and name its own type (e.g. "Loan", "Gold") with its own emoji icon
  and color, chosen from the same pickers Categories uses (`core/ui/pickers.dart`) — every
  custom-type account groups under one "Custom" section on the manage screen, though each
  tile still shows its own individual type name, icon, and color.
- **Loans** — an account that is owed can work out its own interest: floating (each month on
  what is left) or fixed for the year (worked out once a year on what is left, the same every
  month until the next). Interest is added on the day the user picks, and the EMI is recorded
  on its day from the account it is paid from, or waits to be paid by hand. An EMI is one
  expense that also pays the loan down, so it counts in reports and budgets unless the loan
  says otherwise. The loan's page draws the road to zero and what paying extra would save.
  Months from before the app was used can be filled in ("Earlier months"): interest and EMIs
  are worked out from the first EMI to today, any month can be put right by hand, and neither
  today's figure nor any other account changes. Investments have the same.
- **Investments** — steady interest (PPF, deposits: any rate, added monthly, quarterly or
  yearly, with the money-in-by-the-5th rule) or a market price the user updates themselves
  (NPS, shares), with a reminder when it has been a while. Changing a rate never changes
  interest already added. Interest and new values are neither income nor spending.
- **Money coming in** — an account shows what recurring income is still due this month under
  its balance; tapping it lists each one. Nothing is shown when nothing is due.
- **Income & savings rate** — log income (amount, date, optional account, source label,
  note) from a dedicated Income screen under Profile; swipe to delete with undo, same as
  expenses. Kept in its own table, never mixed into `Expenses` — see
  [docs/superpowers/specs/2026-08-23-ux-and-ledger-design.md](docs/superpowers/specs/2026-08-23-ux-and-ledger-design.md)'s
  "separate ledger table" decision, which keeps every existing spend/budget query correct
  by construction rather than by an opt-out guard someone could forget. Once any income is
  logged for a month, Monthly Recap and the monthly/custom reports additionally show net
  cashflow and savings rate — silent (unchanged) for the many users who never touch Income.
- **Transfers & balances** — move money between two of your own accounts (never counted as
  spend or income); each account's detail screen unions its expenses and ledger entries
  (income landed in it, transfers either side of it) into one timeline, the only place those
  two tables are ever combined. A derived running balance — opening balance + every income,
  expense and transfer ever recorded against it — shows on every account and totals up into
  a dashboard card, both computed fresh on read, never stored.
- **Insights** — pure derived math over existing history, no schema of its own: each
  category's current-month spend against its trailing 3-month average, as bars either side of
  a middle line (filtered to a minimum absolute amount so a tiny category's swing isn't
  noise), plus the
  monthly-equivalent total of every active recurring expense/subscription. Reachable from
  Profile; needs a few months of history to have anything to say.
- **Savings goals** — a target amount with a manually-adjusted running total ("Add money" /
  "Take out") rather than anything derived from income/expense activity. A goal can run from
  one month to another and then says what to put aside each month. Once reached, "Use the
  money" records where it went (a transfer, or spent), the goal is marked achieved, and it can
  carry on into the next stretch. Archived rather than deleted.
- **App Lock** — optional biometric or device PIN/pattern unlock (`local_auth`) on cold
  start and every resume from the background, off by default. The one setting excluded
  from backup export — restoring a file on a new device must never lock you out of the app
  you just installed it on. Disabled in Profile on a device with no biometric enrollment
  and no PIN/pattern/passcode set, rather than offering a toggle that would strand you.
- **Note autocomplete** — Quick Add suggests previously-used notes, ranked by how often
  you've typed them, filtered live as you type; fills the space the keypad vacates while
  the note field is focused rather than adding anything new to the screen's layout.
- **Widgets** — iOS WidgetKit (Today, Add expense in two sizes, This month, Lock Screen) + one
  adaptive Android Glance widget, with the app's drawn icons. Quick-add tiles deep-link into a
  pre-filled Add expense (`spendly://quickadd?category=<id>`); read-only widgets refresh after
  any expense.
- **Backup & Restore** — full versioned JSON backup (expenses, categories, budgets, tags,
  accounts, settings, profile), optional AES-256-GCM password protection, save-to-cloud via the OS
  share sheet, auto-backup (daily/weekly/monthly), and restore with a preview + Merge/Replace
  choice. See [docs/backup-schema.md](docs/backup-schema.md).
- **Profile** — name/email/phone, avatar (uploaded photo or colored initials — never a blank
  state), lifetime stats, theme, and a backup-gated "Delete all data".
- **Onboarding** — one-time name-gated welcome screen; the app routes to Home once a name exists.
- **Accessibility & theming** — full light/dark (system default + manual override, 400ms
  crossfade), Dynamic Type, VoiceOver/TalkBack labels including chart summaries, and color is
  never the only signal.

---

## Tech stack

| Concern | Choice |
|---|---|
| UI / framework | Flutter (Dart) |
| State | Riverpod (`flutter_riverpod`) |
| Local DB | Drift (SQLite), schema v24 — money as integer minor units |
| Charts | `fl_chart` |
| Notifications | `flutter_local_notifications` + `timezone` / `flutter_timezone` |
| Reports/export | `pdf`, `excel`, `share_plus` |
| Backup crypto | `cryptography` (AES-256-GCM + PBKDF2) |
| App Lock | `local_auth` (biometric/PIN) |
| Widgets bridge | `home_widget` → native Swift/WidgetKit (iOS) & Kotlin/Glance (Android) |
| Media / files | `image_picker`, `file_picker`, `flutter_colorpicker`, `path_provider` |

Fonts (bundled offline): **Sora** (display) + **Inter** (body). Brand palette: indigo → pink
(`#6366F1` → `#EC4899`).

> Several dependencies are **deliberately pinned** (`file_picker 10.3.10`, `share_plus ^12`)
> for Android toolchain reasons, and iOS deployment target is **26.0** by explicit choice
> (real floor is iOS 14). Read the **Stack / tooling** section of [PROGRESS.md](PROGRESS.md)
> before bumping anything native.

---

## Project layout

```
lib/
├── main.dart · app.dart            # boot + root routing (onboarding vs home), lifecycle hooks
├── core/
│   ├── db/                         # Drift database, schema/migrations, row extensions
│   ├── money/                      # integer-minor-unit Money type + locale formatting
│   ├── notify/                     # local notifications (budget alerts, monthly report)
│   ├── theme/                      # tokens, light/dark ThemeData
│   ├── ui/                         # the phone app's look: colours, type, motion, controls
│   └── widgets/                    # older shared pieces, now mostly the Mac app's
└── features/
    ├── onboarding/                 # welcome screen
    ├── home/                       # dashboard + charts + providers
    ├── expenses/                   # quick add, all-transactions, repository, recurrence
    ├── accounts/                   # cash/bank/card/wallet accounts, manage screen
    ├── ledger/                     # income entries, transfers, cashflow/balance math
    ├── goals/                      # savings goals: time frames, achieved, carry on
    ├── insights/                   # category trend + subscriptions math, feed screen
    ├── security/                   # App Lock: local_auth wrapper, lock screen
    ├── categories/                 # tile grid with drag to reorder, edit screen, archived
    ├── budgets/                    # per-month budget setup + repository
    ├── reports/                    # monthly/custom reports, export (PDF/CSV)
    ├── recap/                      # monthly recap: auto-shown summary + manual replay from Profile
    ├── plans/                      # loans and investments: interest, EMI, values
    ├── tags/                       # events: list, edit, per-event reports, archived
    ├── profile/                    # profile hub, edit, avatar picker, lifetime stats
    ├── backup/                     # backup/restore, crypto, format, auto-backup
    ├── widgets/                    # home-widget snapshot + refresh bridge
    ├── settings/                   # theme mode provider
    └── dev/                        # debug data screen (dev-only tooling)

ios/SpendlyWidget/                  # Swift WidgetKit extension (4 widget variants)
android/app/src/main/kotlin/.../widget/   # Kotlin Glance widget + receiver
docs/architecture.md                # arc42 architecture doc
docs/adr/                           # 9 architecture decision records
docs/known-issues.md                # known-issues ledger
docs/backup-schema.md               # versioned backup file format (v1→v3)
docs/requirement_docs/              # requirements + interactive prototype
test/                               # unit tests, plus design/: every screen drawn and driven
```

---

## Getting started

```bash
flutter pub get
dart run build_runner build      # regenerate Drift code after any schema change
flutter run                      # pick an iOS simulator or Android emulator
flutter analyze && flutter test  # 190 tests
```

The DB (`spendly.sqlite`) is created on first launch in the app documents directory and
seeded with 18 default categories. No configuration or account is required.

---

## Documentation

- 📋 **[Product Requirements](docs/requirement_docs/spendly-requirements.md)** — full functional
  (FR-*) and non-functional spec, information architecture, screen list.
- 🎨 **[Interactive Prototype](docs/requirement_docs/spendly-prototype.html)** — clickable
  mockups of every screen in light & dark themes (open in a browser).
- 🏛️ **[Architecture](docs/architecture.md)** — arc42-format architecture overview.
- 🧭 **[ADRs](docs/adr/)** — 9 architecture decision records (feature-first structure,
  Riverpod state/DI, Drift local persistence, no-cloud-sync, widget-bridge shared storage,
  push-based widget refresh, imperative navigation, money/currency model, testing strategy).
- ⚠️ **[Known Issues](docs/known-issues.md)** — ledger of known gaps/limitations.
- 💾 **[Backup Schema](docs/backup-schema.md)** — the versioned JSON backup file format and
  Merge/Replace algorithms.
- 📈 **[PROGRESS.md](PROGRESS.md)** — sprint-by-sprint build log, locked decisions, and
  dependency/native-build notes.

---

## Key decisions

- **Single currency (INR ₹)** with locale formatting; multi-currency is a v2 candidate.
- **Offline-first, no backend.** Cloud "sync" is share-sheet save/restore only — no account.
- **Recurring expenses remind, never auto-log** — the user confirms on the due date. The one
  exception is a loan's EMI or an investment's monthly deposit with "Pay it for me" on, which
  the user switches on per account.
- **Backups are optionally password-protected** (AES-256-GCM + PBKDF2), per the user's choice.
- **Auto-backup runs on app launch/resume** (no background service), default weekly.
- **Categories and expenses carry a stable `externalId`** (since schema v7), independent of the
  local row ID, used to match records across devices during a backup Merge.
