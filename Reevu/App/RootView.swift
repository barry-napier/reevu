import SwiftData
import SwiftUI

/// One layout that grows with the window, like the design:
///   under 1024 wide: one column, tabs at the bottom, + button   (phone)
///   1024 and up:     side list + page                           (tablet, laptop)
///   1280 and up:     side list + page + week panel              (desktop)
struct RootView: View {
    @AppStorage("theme") private var themeRaw = ThemeName.paper.rawValue
    @AppStorage("startedOn") private var startedOn: Double = 0
    @State private var app = AppState()

    private var palette: Palette { .of(ThemeName(rawValue: themeRaw) ?? .paper) }

    /// "day 472 of carrying one": days since the journal was first opened.
    private var dayCount: Int {
        guard startedOn > 0 else { return 1 }
        let start = Calendar.current.startOfDay(for: Date(timeIntervalSince1970: startedOn))
        let days = Calendar.current.dateComponents([.day], from: start, to: .now).day ?? 0
        return days + 1
    }

    var body: some View {
        @Bindable var app = app
        let p = palette
        Group {
            if startedOn == 0 {
                SplashView(dayCount: dayCount) {
                    withAnimation(.easeOut(duration: 0.3)) { startedOn = Date.now.timeIntervalSince1970 }
                }
            } else {
                GeometryReader { g in
                    if g.size.width >= 1024 {
                        wide(width: g.size.width)
                    } else {
                        compact
                    }
                }
                .background(p.bg.ignoresSafeArea())
            }
        }
        .environment(\.palette, p)
        .environment(app)
        .preferredColorScheme(p.scheme)
        .tint(p.ink)
        .fontDesign(.default)
        .background(newEntryShortcut)
        .sheet(item: $app.editor) { request in
            EntryEditor(request: request).themed(p, app)
        }
        .sheet(isPresented: $app.showSettings) {
            SettingsView().themed(p, app)
        }
        .sheet(isPresented: $app.showWeek) {
            ScrollView {
                WeekScreen { day in
                    app.showWeek = false
                    app.open(day)
                }
                .padding(.top, 24)
            }
            .background(p.paper)
            #if os(macOS)
            .frame(width: 460, height: 640)
            #endif
            .themed(p, app)
        }
    }

    @ViewBuilder private var page: some View {
        switch app.page {
        case .today: TodayScreen(day: app.day).id(app.day.key)
        case .month: MonthScreen()
        case .future: FutureScreen()
        case .habits: HabitsScreen()
        case .index: IndexScreen()
        }
    }

    private var compact: some View {
        VStack(spacing: 0) {
            TopBar()
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    page
                    RuleLine().padding(.horizontal, 20).padding(.top, 12)
                    Aside(inline: true)
                }
                .padding(.bottom, 80)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(palette.paper)
            .overlay(alignment: .bottomTrailing) {
                NewEntryButton().padding(.trailing, 18).padding(.bottom, 18)
            }
            TabBar()
        }
    }

    private func wide(width: CGFloat) -> some View {
        let gutter = min(max(28, width * 0.05), 72)
        return HStack(spacing: 0) {
            ScrollView { Rail(dayCount: dayCount).frame(minHeight: 600) }
                .frame(width: 240)
                .background(palette.ruleSoft)
                #if os(macOS)
                .safeAreaPadding(.top, 12)
                #endif
            Rectangle().fill(palette.rule).frame(width: 1)
            ScrollView {
                page.padding(.horizontal, gutter - 20).padding(.top, 22).padding(.bottom, 40)
            }
            .background(palette.paper)
            if width >= 1280 {
                Rectangle().fill(palette.rule).frame(width: 1)
                ScrollView { Aside() }
                    .frame(width: 320)
                    .background(palette.paper)
            }
        }
        .ignoresSafeArea(.container, edges: .top)
    }

    /// ⌘N writes a new entry, on the Mac and on iPad with a keyboard.
    private var newEntryShortcut: some View {
        Button("New Entry") { app.newEntry() }
            .keyboardShortcut("n", modifiers: .command)
            .opacity(0)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

private extension View {
    /// Sheets get the same colors and state as the window behind them.
    func themed(_ p: Palette, _ app: AppState) -> some View {
        environment(\.palette, p).environment(app).preferredColorScheme(p.scheme).tint(p.ink)
    }
}
