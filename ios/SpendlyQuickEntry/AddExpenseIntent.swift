import AppIntents
import Foundation

// Back Tap / Shortcuts "Add Expense" — the native half. Setup steps are in
// ios/SpendlyQuickEntry/README.md; the Dart half is
// lib/features/quick_entry/quick_entry_sync.dart (read its header comment for
// the full protocol — the key names below MUST match QuickEntryKeys there).
//
// This extension cannot open Spendly's SQLite file (it lives in the app
// sandbox), so it only does two things through the App Group UserDefaults the
// home-screen widgets already use:
//   • READS the category / account lists the app published, for the pickers.
//   • APPENDS the entry to a small queue. The app imports it the next time it
//     starts or resumes.

/// Must match Runner.entitlements, SpendlyWidget.entitlements and the Dart
/// `widgetAppGroupId`.
private let appGroupId = "group.com.spendly.spendly"

private enum Keys {
    static let categories = "quickEntryCategories"   // written by Dart
    static let accounts = "quickEntryAccounts"       // written by Dart
    static let acked = "quickEntryAcked"             // written by Dart
    static let nextSeq = "quickEntryNextSeq"         // written by this file
    static let pendingPrefix = "quickEntryPending."  // written by this file
}

// MARK: - Errors

enum QuickEntryError: Error, CustomLocalizedStringResourceConvertible {
    case invalidAmount
    case invalidCategory
    case storeUnavailable

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .invalidAmount:
            return "Enter an amount greater than zero."
        case .invalidCategory:
            return "That category isn't available. Open Spendly once to refresh the list."
        case .storeUnavailable:
            return "Couldn't reach Spendly's shared storage. Open Spendly once, then try again."
        }
    }
}

// MARK: - Picker data (published by the Flutter app)

private struct OptionDTO: Decodable {
    let id: Int
    let name: String
    let icon: String?
}

private func loadOptions(_ key: String) -> [OptionDTO] {
    guard let defaults = UserDefaults(suiteName: appGroupId),
          let json = defaults.string(forKey: key),
          let data = json.data(using: .utf8),
          let options = try? JSONDecoder().decode([OptionDTO].self, from: data)
    else { return [] }
    return options
}

struct CategoryEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Category")
    static let defaultQuery = CategoryQuery()

    /// The Dart-side category id, as a string.
    let id: String
    let name: String
    let icon: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(icon) \(name)")
    }
}

struct CategoryQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [CategoryEntity] {
        allCategories().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [CategoryEntity] {
        allCategories()
    }

    private func allCategories() -> [CategoryEntity] {
        loadOptions(Keys.categories).map {
            CategoryEntity(id: String($0.id), name: $0.name, icon: $0.icon ?? "")
        }
    }
}

struct AccountEntity: AppEntity {
    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Account")
    static let defaultQuery = AccountQuery()

    /// The Dart-side account id as a string, or `AccountEntity.noneId`.
    let id: String
    let name: String

    /// "No account" mirrors Quick Add, where an expense needs no account.
    static let noneId = "none"
    static let none = AccountEntity(id: noneId, name: "No account")

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(name)")
    }
}

struct AccountQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [AccountEntity] {
        allAccounts().filter { identifiers.contains($0.id) }
    }

    func suggestedEntities() async throws -> [AccountEntity] {
        allAccounts()
    }

    /// The app's accounts (default first, as published), then "No account".
    private func allAccounts() -> [AccountEntity] {
        loadOptions(Keys.accounts).map {
            AccountEntity(id: String($0.id), name: $0.name)
        } + [AccountEntity.none]
    }
}

// MARK: - Pending queue (read by the Flutter app)

private enum PendingQueue {
    /// Appends one entry. Entry first, THEN `nextSeq` — the app only reads
    /// entries below `nextSeq`, so it can never see a half-written one.
    static func enqueue(amountMinor: Int, categoryId: Int, accountId: Int?, note: String?) throws {
        guard let defaults = UserDefaults(suiteName: appGroupId) else {
            throw QuickEntryError.storeUnavailable
        }

        let seq = Int(defaults.string(forKey: Keys.nextSeq) ?? "") ?? 0

        var payload: [String: Any] = [
            "id": UUID().uuidString.lowercased(),
            "amountMinor": amountMinor,
            "categoryId": categoryId,
            "createdAt": ISO8601DateFormatter().string(from: Date()),
        ]
        if let accountId = accountId { payload["accountId"] = accountId }
        if let note = note, !note.isEmpty { payload["note"] = note }

        let data = try JSONSerialization.data(withJSONObject: payload)
        guard let json = String(data: data, encoding: .utf8) else {
            throw QuickEntryError.storeUnavailable
        }

        defaults.set(json, forKey: Keys.pendingPrefix + String(seq))
        defaults.set(String(seq + 1), forKey: Keys.nextSeq)

        prune(defaults)
    }

    /// Drops entries the app has already imported (everything at or below its
    /// `acked` mark). Only looks back a bounded window — entries older than
    /// that were pruned by an earlier run.
    private static func prune(_ defaults: UserDefaults) {
        guard let acked = Int(defaults.string(forKey: Keys.acked) ?? ""), acked >= 0 else { return }
        let from = max(0, acked - 200)
        for seq in from...acked {
            defaults.removeObject(forKey: Keys.pendingPrefix + String(seq))
        }
    }
}

// MARK: - The intent

struct AddExpenseIntent: AppIntent {
    static let title: LocalizedStringResource = "Add Expense"
    static let description = IntentDescription(
        "Log an expense in Spendly without opening the app."
    )

    /// The whole point: runs in this extension, Spendly never launches.
    static let openAppWhenRun = false

    /// Needs the phone to be authenticated (so a stranger holding a locked
    /// phone can't log expenses from the lock screen). Back Tap on an
    /// unlocked phone is unaffected.
    static let authenticationPolicy: IntentAuthenticationPolicy = .requiresAuthentication

    // The system asks for each missing required parameter in this order:
    // amount → category → account → (note, asked explicitly in perform()).

    @Parameter(title: "Amount", requestValueDialog: "How much did you spend?")
    var amount: Double

    @Parameter(title: "Category", requestValueDialog: "Which category?")
    var category: CategoryEntity

    @Parameter(title: "Account", requestValueDialog: "Which account?")
    var account: AccountEntity

    @Parameter(title: "Note")
    var note: String?

    func perform() async throws -> some IntentResult & ProvidesDialog {
        guard amount.isFinite, amount > 0, amount < 1_000_000_000 else {
            throw QuickEntryError.invalidAmount
        }
        guard let categoryId = Int(category.id) else {
            throw QuickEntryError.invalidCategory
        }
        // nil for "No account" (its id isn't an Int).
        let accountId = Int(account.id)

        // Optional parameters aren't prompted automatically, so ask for the
        // note here — last, as in Quick Add. Blank (or "-") means no note.
        var typedNote = note
        if typedNote == nil {
            let answer: String? = try await $note.requestValue(
                "Add a note? Send blank or - to skip."
            )
            typedNote = answer
        }
        let trimmed = typedNote?.trimmingCharacters(in: .whitespacesAndNewlines)
        let finalNote = (trimmed == nil || trimmed == "" || trimmed == "-") ? nil : trimmed

        // Whole minor units (paise/cents), rounded — never a raw double.
        let amountMinor = Int((amount * 100).rounded())
        guard amountMinor > 0 else { throw QuickEntryError.invalidAmount }

        try PendingQueue.enqueue(
            amountMinor: amountMinor,
            categoryId: categoryId,
            accountId: accountId,
            note: finalNote
        )

        let shown = String(format: "%.2f", Double(amountMinor) / 100)
        return .result(dialog: "Added \(shown) to \(category.name). It will appear in Spendly next time you open it.")
    }
}

// MARK: - Extension entry point

@main
struct SpendlyQuickEntryExtension: AppIntentsExtension {}
