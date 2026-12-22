import WidgetKit
import SwiftUI

// MARK: - Shared data

/// App Group id — must match Runner.entitlements, SpendlyWidget.entitlements,
/// and the Dart `widgetAppGroupId`.
private let appGroupId = "group.com.spendly.spendly"

struct TrendBar: Decodable { let label: String; let heightPct: Int }

struct QuickCategory: Decodable {
    let id: Int
    let icon: String
    let name: String
    /// ARGB, as stored by the app. Missing until the app has been opened once
    /// after updating.
    let color: Int?

    var tint: Color { Color(argb: color ?? 0xFF6366F1) }
    var url: URL { URL(string: "spendly://quickadd?category=\(id)&homeWidget")! }
}

/// Snapshot read from the App Group UserDefaults (written by the Flutter app via
/// home_widget). Missing store → safe zeros, so a fresh widget renders blankly
/// rather than crashing.
struct Snapshot {
    let todayTotal: String
    let monthTotal: String
    let budgetPct: Int
    let budgetLeft: String
    let hasBudget: Bool
    let trend: [TrendBar]
    let quickAdd: [QuickCategory]

    static func load() -> Snapshot {
        let d = UserDefaults(suiteName: appGroupId)
        func str(_ k: String, _ fallback: String = "—") -> String { d?.string(forKey: k) ?? fallback }
        func decode<T: Decodable>(_ k: String, _ type: T.Type) -> T? {
            guard let s = d?.string(forKey: k), let data = s.data(using: .utf8) else { return nil }
            return try? JSONDecoder().decode(T.self, from: data)
        }
        return Snapshot(
            todayTotal: str("todayTotal", "₹0"),
            monthTotal: str("monthTotal", "₹0"),
            budgetPct: Int(str("budgetPct", "0")) ?? 0,
            budgetLeft: str("budgetLeft", ""),
            hasBudget: str("hasBudget", "false") == "true",
            trend: decode("trend", [TrendBar].self) ?? [],
            quickAdd: decode("quickAdd", [QuickCategory].self) ?? []
        )
    }
}

// MARK: - Timeline

struct SpendlyEntry: TimelineEntry {
    let date: Date
    let snapshot: Snapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SpendlyEntry {
        SpendlyEntry(date: Date(), snapshot: Snapshot.load())
    }
    func getSnapshot(in context: Context, completion: @escaping (SpendlyEntry) -> Void) {
        completion(SpendlyEntry(date: Date(), snapshot: Snapshot.load()))
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<SpendlyEntry>) -> Void) {
        // The app pushes fresh data via reloadTimelines after every write, so a
        // single entry is enough; refresh again in an hour as a safety net.
        let entry = SpendlyEntry(date: Date(), snapshot: Snapshot.load())
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date())!
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

// MARK: - Look

extension Color {
    init(argb: Int) {
        self.init(
            .sRGB,
            red: Double((argb >> 16) & 0xFF) / 255,
            green: Double((argb >> 8) & 0xFF) / 255,
            blue: Double(argb & 0xFF) / 255)
    }
}

/// The app's header gradient, tuned to a widget's squarer shape.
private let hero = LinearGradient(
    stops: [
        .init(color: Color(argb: 0xFF4F46E5), location: 0),
        .init(color: Color(argb: 0xFF6366F1), location: 0.6),
        .init(color: Color(argb: 0xFFA855C9), location: 1),
    ],
    startPoint: .topLeading, endPoint: .bottomTrailing)
private let plum = Color(argb: 0xFF1B1533)
private let pink = Color(argb: 0xFFEC4899)

/// The SF Symbol nearest to each icon the app draws. Keyed by the emoji the
/// app stores, like `category_icons.dart`; anything missing shows its emoji.
private let symbols: [String: String] = [
    "🍔": "fork.knife", "🚕": "car.fill", "🛒": "bag.fill", "🧾": "doc.text.fill",
    "🎬": "film.fill", "💊": "pills.fill", "🏠": "house.fill", "📦": "shippingbox.fill",
    "☕": "cup.and.saucer.fill", "🍺": "mug.fill", "🎁": "gift.fill", "✈": "airplane",
    "⛽": "fuelpump.fill", "📱": "iphone", "💡": "lightbulb.fill", "👕": "tshirt.fill",
    "🏥": "cross.case.fill", "🎓": "graduationcap.fill", "🐶": "pawprint.fill",
    "💇": "scissors", "🏋": "dumbbell.fill", "🎮": "gamecontroller.fill", "📚": "book.fill",
    "🚌": "bus.fill", "💳": "creditcard.fill", "💰": "dollarsign.circle.fill",
    "🍎": "basket.fill", "🌮": "takeoutbag.and.cup.and.straw.fill", "🎧": "headphones",
    "🛍": "cart.fill", "🏦": "building.columns.fill", "🛡": "shield.fill", "📺": "tv.fill",
    "🌐": "globe", "💧": "drop.fill", "🅿": "parkingsign", "🚗": "car.side.fill",
    "📈": "chart.line.uptrend.xyaxis", "💼": "briefcase.fill", "🎗": "heart.fill",
    "👶": "stroller.fill", "🐾": "hare.fill", "🧺": "washer.fill", "🖥": "desktopcomputer",
    "🎂": "birthday.cake.fill", "🧳": "suitcase.fill", "🍕": "fork.knife.circle.fill",
    "🧧": "indianrupeesign", "🔧": "wrench.fill", "🧴": "bubbles.and.sparkles.fill",
]

struct CategoryIcon: View {
    let emoji: String
    let size: CGFloat

    var body: some View {
        let key = emoji.replacingOccurrences(of: "\u{FE0F}", with: "")
        if let name = symbols[key], UIImage(systemName: name) != nil {
            Image(systemName: name).font(.system(size: size, weight: .semibold))
        } else {
            Text(emoji).font(.system(size: size))
        }
    }
}

/// One line that shrinks before it cuts anything off.
private struct Amount: View {
    let text: String
    let size: CGFloat

    var body: some View {
        Text(text)
            .font(.system(size: size, weight: .bold))
            .tracking(-0.02 * size)
            .lineLimit(1)
            .minimumScaleFactor(0.5)
            .contentTransition(.numericText())
    }
}

/// Six months, this one in pink.
private struct MonthBars: View {
    let trend: [TrendBar]

    var body: some View {
        GeometryReader { geo in
            HStack(alignment: .bottom, spacing: 5) {
                ForEach(Array(trend.enumerated()), id: \.offset) { i, bar in
                    let current = i == trend.count - 1
                    RoundedRectangle(cornerRadius: 5, style: .continuous)
                        .fill(current ? pink : Color.white.opacity(0.2))
                        .frame(height: max(8, geo.size.height * CGFloat(bar.heightPct) / 100))
                        .widgetAccentable(current)
                }
            }
            .frame(maxHeight: .infinity, alignment: .bottom)
        }
        .accessibilityHidden(true)
    }
}

/// How much of the budget is used.
private struct BudgetRing: View {
    let percent: Int
    let width: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.22), lineWidth: width)
            Circle()
                .trim(from: 0, to: min(1, CGFloat(percent) / 100))
                .stroke(Color.white, style: StrokeStyle(lineWidth: width, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .widgetAccentable()
            Text("\(percent)%")
                .font(.system(size: 15, weight: .bold))
                .minimumScaleFactor(0.6)
        }
        .padding(width / 2)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(percent) percent of your budget used")
    }
}

// MARK: - Widget views

struct TodayView: View {
    let snapshot: Snapshot

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Today").font(.system(size: 13, weight: .medium)).opacity(0.75)
            Amount(text: snapshot.todayTotal, size: 30)
            Spacer(minLength: 10)
            MonthBars(trend: snapshot.trend).frame(maxHeight: 60)
        }
        .padding(16)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .containerBackground(for: .widget) { plum }
    }
}

/// iPhone allows one tap target in a small widget and several in a medium one,
/// so small is one big button and medium has a tile per category.
struct QuickAddView: View {
    let snapshot: Snapshot
    @Environment(\.colorScheme) private var scheme
    @Environment(\.widgetFamily) private var family

    private var dark: Bool { scheme == .dark }
    private var ink: Color { dark ? .white : Color(argb: 0xFF14141C) }

    var body: some View {
        content
            .padding(16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .containerBackground(for: .widget) {
                dark ? Color(argb: 0xFF16161F) : Color.white
            }
    }

    @ViewBuilder private var content: some View {
        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 0) {
                Image(systemName: "plus")
                    .font(.system(size: 26, weight: .semibold))
                    .foregroundStyle(.white)
                    .frame(width: 60, height: 60)
                    .background(hero, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                Spacer(minLength: 8)
                Text("Add expense")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text("\(snapshot.todayTotal) today")
                    .font(.system(size: 13))
                    .foregroundStyle(ink.opacity(0.65))
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .widgetURL(URL(string: "spendly://quickadd?homeWidget"))
        } else {
            VStack(alignment: .leading, spacing: 10) {
                Text("Add expense")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(ink)
                HStack(spacing: 10) {
                    ForEach(snapshot.quickAdd.prefix(4), id: \.id) { cat in
                        Link(destination: cat.url) {
                            VStack(spacing: 6) {
                                CategoryIcon(emoji: cat.icon, size: 24)
                                    .foregroundStyle(cat.tint.mix(with: .white, by: dark ? 0.26 : 0))
                                    .frame(maxHeight: .infinity)
                                Text(cat.name)
                                    .font(.system(size: 12, weight: .medium))
                                    .foregroundStyle(ink)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            .padding(.vertical, 12)
                            .padding(.horizontal, 4)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .background(
                                cat.tint.opacity(0.16),
                                in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                        }
                        .accessibilityLabel("Add \(cat.name)")
                    }
                }
            }
        }
    }
}

struct MonthView: View {
    let snapshot: Snapshot

    var body: some View {
        VStack(spacing: 0) {
            HStack(spacing: 14) {
                if snapshot.hasBudget {
                    BudgetRing(percent: snapshot.budgetPct, width: 8)
                        .frame(width: 64, height: 64)
                }
                VStack(alignment: .leading, spacing: 0) {
                    Text("This month").font(.system(size: 13, weight: .medium)).opacity(0.85)
                    Amount(text: snapshot.monthTotal, size: 28)
                    Text(snapshot.hasBudget
                         ? "\(snapshot.budgetLeft) left to spend"
                         : "\(snapshot.todayTotal) today")
                        .font(.system(size: 13))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
            Spacer(minLength: 8)
            HStack(spacing: 8) {
                ForEach(snapshot.quickAdd.prefix(4), id: \.id) { cat in
                    Link(destination: cat.url) {
                        CategoryIcon(emoji: cat.icon, size: 17)
                            .frame(maxWidth: .infinity, minHeight: 34, maxHeight: 40)
                            .background(
                                Color.white.opacity(0.18),
                                in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    }
                    .accessibilityLabel("Add \(cat.name)")
                }
            }
        }
        .padding(16)
        .foregroundStyle(.white)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .containerBackground(for: .widget) { hero }
    }
}

struct LockView: View {
    let snapshot: Snapshot
    @Environment(\.widgetFamily) private var family

    var body: some View {
        content.containerBackground(for: .widget) { Color.clear }
    }

    @ViewBuilder private var content: some View {
        switch family {
        case .accessoryInline:
            Text("\(snapshot.monthTotal) this month")
        case .accessoryCircular:
            if snapshot.hasBudget {
                Gauge(value: Double(snapshot.budgetPct), in: 0...100) {
                    Image(systemName: "indianrupeesign")
                } currentValueLabel: {
                    Text("\(snapshot.budgetPct)%")
                }
                .gaugeStyle(.accessoryCircularCapacity)
                .accessibilityLabel("Budget used, \(snapshot.budgetPct) percent")
            } else {
                ZStack {
                    AccessoryWidgetBackground()
                    Text(snapshot.monthTotal)
                        .font(.system(size: 15, weight: .bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.4)
                        .padding(5)
                }
                .accessibilityLabel("\(snapshot.monthTotal) this month")
            }
        default:
            VStack(alignment: .leading, spacing: 1) {
                Text("This month").font(.system(size: 12, weight: .medium)).opacity(0.8)
                Amount(text: snapshot.monthTotal, size: 21).widgetAccentable()
                if snapshot.hasBudget {
                    Gauge(value: Double(snapshot.budgetPct), in: 0...100) { EmptyView() }
                        .gaugeStyle(.accessoryLinearCapacity)
                } else {
                    Text("\(snapshot.todayTotal) today").font(.system(size: 12)).opacity(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Widget definitions

struct SpendlyTodayWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SpendlyTodayWidget", provider: Provider()) { entry in
            TodayView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Today")
        .description("What you spent today, and your last six months.")
        .supportedFamilies([.systemSmall])
        .contentMarginsDisabled()
    }
}

struct SpendlyQuickAddWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SpendlyQuickAddWidget", provider: Provider()) { entry in
            QuickAddView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Add expense")
        .description("Straight to the number pad, or to a category in the wider size.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct SpendlyMonthWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SpendlyMonthWidget", provider: Provider()) { entry in
            MonthView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("This month")
        .description("The month so far, what's left of your budget, and quick add.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct SpendlyLockWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "SpendlyLockWidget", provider: Provider()) { entry in
            LockView(snapshot: entry.snapshot)
        }
        .configurationDisplayName("Month so far")
        .description("This month's spending on your Lock Screen.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

@main
struct SpendlyWidgetBundle: WidgetBundle {
    var body: some Widget {
        SpendlyTodayWidget()
        SpendlyQuickAddWidget()
        SpendlyMonthWidget()
        SpendlyLockWidget()
    }
}
