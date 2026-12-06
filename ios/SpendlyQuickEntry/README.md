# Spendly Quick Entry (Back Tap → Add Expense)

Log an expense from anywhere on the iPhone — double-tap the back of the phone,
answer a few system prompts (amount → category → account → note), done.
Spendly never opens.

The Swift in this folder is an **App Intents extension**. It can't be added by
editing files alone (it needs an Xcode target), so do the one-time setup below.

## How it works

```
Back Tap ─▶ Shortcut ─▶ "Add Expense" intent (this extension)
                           │ reads category/account lists  ◀── published by Spendly
                           │ appends the entry to a queue  ──▶ imported by Spendly
                           ▼                                     on next start/resume
                  App Group UserDefaults (group.com.spendly.spendly)
```

The Dart side is `lib/features/quick_entry/quick_entry_sync.dart` (its header
comment documents the queue protocol). Because the extension can't open
Spendly's database, **a logged expense shows up in Spendly (totals, budgets,
widgets) the next time you open the app** — not instantly.

## One-time Xcode setup

1. Open `ios/Runner.xcworkspace` in Xcode.
2. **File ▸ New ▸ Target… ▸ iOS ▸ App Intents Extension.**
   - Product Name: `SpendlyQuickEntry`
   - Team: the same one the Runner and SpendlyWidget targets use
   - Bundle Identifier should come out as `com.spendly.keyur.SpendlyQuickEntry`
     (the widget is `com.spendly.keyur.SpendlyWidget`)
   - If asked to "Activate scheme", choose **Cancel** (keep the Runner scheme).
3. Xcode generates a stub Swift file in the new target. **Delete it**
   (Move to Trash), then **right-click the `SpendlyQuickEntry` group ▸ Add Files
   to "Runner"…** and pick `AddExpenseIntent.swift` from this folder. Tick the
   `SpendlyQuickEntry` target **only**.
4. Select the `SpendlyQuickEntry` target:
   - **General ▸ Minimum Deployments:** iOS 26.0 (same as the other targets).
   - **Signing & Capabilities ▸ + Capability ▸ App Groups**, and tick
     `group.com.spendly.spendly` (the same group Runner and the widget use).
5. Confirm Runner embeds it: **Runner target ▸ General ▸ Frameworks, Libraries,
   and Embedded Content** (or Build Phases ▸ Embed Foundation Extensions)
   lists `SpendlyQuickEntry.appex`. Xcode normally adds this itself.
6. Build and run **Runner** on your iPhone as usual. Open Spendly once so it
   publishes your categories and accounts to the extension.

## Set up Back Tap

1. **Shortcuts app ▸ + ▸ Add Action ▸ search "Spendly" ▸ Add Expense.**
   Leave Amount / Category / Account empty (they'll be asked each time).
   Name the shortcut e.g. "Add expense".
2. **Settings ▸ Accessibility ▸ Touch ▸ Back Tap ▸ Double Tap** (or Triple Tap)
   ▸ pick **Add expense** under *Shortcuts*.

## Things to check on the device

These behaviours depend on iOS and couldn't be verified without a device:

- Prompt order is Amount → Category → Account → Note.
- The **Note** prompt: does it accept a blank answer to skip? If not, type `-`
  (also treated as "no note").
- The result sheet appears and the expense shows in Spendly after opening it.
- A new category/account created in Spendly shows up in the pickers (Spendly
  republishes the lists when they change).
- If the Add Expense action doesn't appear in the Shortcuts app, open Spendly
  once, force-quit Shortcuts, and check again.
