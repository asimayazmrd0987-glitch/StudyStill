import Combine
import FamilyControls
import ManagedSettings
import SwiftUI

@main
struct StillStudyApp: App {
  @StateObject private var model = Coordinator()
  var body: some Scene {
    WindowGroup { Root().environmentObject(model) }
  }
}

extension Color {
  static let pine = Color(red: 0.075, green: 0.25, blue: 0.21)
  static let paper = Color(red: 0.976, green: 0.97, blue: 0.94)
  static let sage = Color(red: 0.69, green: 0.82, blue: 0.64)
}

struct Root: View {
  @EnvironmentObject var model: Coordinator
  @Environment(\.scenePhase) var phase
  @Environment(\.colorScheme) var scheme
  @AppStorage("intro") var intro = true
  @State var tab = 0
  @State var now = Date()
  let ticks = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
  var body: some View {
    TabView(selection: $tab) {
      NavigationStack { Today(now: now) }.tabItem { Label("Today", systemImage: "sun.horizon") }
        .tag(0)
      NavigationStack { ScheduleView(tab: $tab) }.tabItem {
        Label("Schedule", systemImage: "calendar")
      }.tag(1)
      NavigationStack { Preferences() }.tabItem {
        Label("Settings", systemImage: "slider.horizontal.3")
      }.tag(2)
    }
    .tint(scheme == .dark ? Color.sage : Color.pine)
    .sheet(isPresented: $intro) {
      ScrollView {
        VStack(alignment: .leading, spacing: 20) {
          Image(systemName: "book.pages.fill").font(.largeTitle)
          Text("Make room for study.").font(.largeTitle.bold())
          Text("You choose what to pause. You can stop at any time.")
          Text(
            "Apple Screen Time lets you cover distracting apps and supported websites. Your choices stay on this iPhone. Calls and notifications have separate settings."
          )
          Button("Allow Screen Time") {
            intro = false
            Task { await model.request() }
          }.buttonStyle(.borderedProminent)
          Button("Continue with a timer") {
            model.rule.mode = .timer
            intro = false
          }
        }.padding(30)
      }.interactiveDismissDisabled()
    }
    .alert(
      "Still Study",
      isPresented: Binding(get: { model.alert != nil }, set: { if !$0 { model.alert = nil } })
    ) {
      Button("OK") { model.alert = nil }
    } message: {
      Text(model.alert ?? "")
    }
    .onAppear { model.refresh(repair: true) }
    .onChange(of: phase) { _, state in
      if state == .active {
        now = Date()
        model.refresh(repair: true)
        model.updateNotifications()
      }
    }
    .onReceive(ticks) { value in
      guard phase == .active else { return }
      now = value
      if let run = model.book.active {
        if run.slot.end <= value { model.refresh() }
      } else if model.book.plans.contains(where: { $0.occurrence(value) != nil }) {
        model.refresh()
      }
    }
    .onReceive(
      NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)
    ) { _ in model.refresh(repair: true) }
  }
}
struct Landscape: View {
  var kicker: String
  var number: String
  var detail: String
  var body: some View {
    VStack(alignment: .leading, spacing: 6) {
      Text(kicker.uppercased()).font(.caption.weight(.semibold)).tracking(2)
      Text(number).font(.system(size: 48, weight: .regular, design: .serif)).monospacedDigit()
        .minimumScaleFactor(0.6).lineLimit(2)
      Text(detail).font(.subheadline)
    }
    .foregroundStyle(Color.paper).padding(20).frame(maxWidth: .infinity, alignment: .leading)
    .padding(.bottom, 42)
    .background(alignment: .bottom) {
      Canvas { context, size in
        let w = size.width
        let h = size.height
        context.fill(
          Path(ellipseIn: CGRect(x: w - 92, y: 4, width: 50, height: 50)),
          with: .color(Color(red: 1, green: 0.81, blue: 0.51)))
        for i in 0..<3 {
          var path = Path()
          path.move(to: CGPoint(x: 0, y: 55 + CGFloat(i) * 12))
          path.addCurve(
            to: CGPoint(x: w, y: 23 + CGFloat(i) * 23),
            control1: CGPoint(x: w * 0.45, y: CGFloat(i) * 52),
            control2: CGPoint(x: w * 0.63, y: 120 - CGFloat(i) * 18))
          path.addLine(to: CGPoint(x: w, y: h))
          path.addLine(to: CGPoint(x: 0, y: h))
          path.closeSubpath()
          context.fill(path, with: .color(Color.sage.opacity(0.36 + Double(i) * 0.17)))
        }
      }.frame(height: 90).accessibilityHidden(true)
    }
    .background(Color.pine).clipShape(RoundedRectangle(cornerRadius: 24))
  }
}
struct LargeButton: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label.font(.headline).frame(maxWidth: .infinity, minHeight: 52)
      .foregroundStyle(Color.paper).background(Color.pine).clipShape(
        RoundedRectangle(cornerRadius: 16)
      ).opacity(configuration.isPressed ? 0.72 : 1)
  }
}

struct Today: View {
  @EnvironmentObject var model: Coordinator
  @Environment(\.colorScheme) var scheme
  @AppStorage("minutes") var minutes = 25
  @AppStorage("goal") var goal = ""
  @AppStorage("goalPlan") var goalPlan = ""
  @AppStorage("checked") var reviewed = false
  @State var custom = false
  @State var confirmEnd = false
  @State var shortSession = false
  @State var showProfile = false
  @State var exact: Plan?
  @State var tryEssential = false
  let now: Date
  var end: Date {
    minutes == 0 ? Timing.midnight(after: now) : now.addingTimeInterval(Double(minutes) * 60)
  }
  var length: String {
    minutes == 0 ? "Until midnight" : minutes == 1440 ? "24 hours" : String(minutes) + " min"
  }
  var next: Date? { model.book.plans.compactMap { $0.next(now) }.min() }
  func start(timer: Bool = false) {
    var r = model.rule
    if timer { r.mode = .timer }
    if r.mode != .timer && (!model.authorized || r.problem != nil) {
      showProfile = true
      return
    }
    if r.mode == .essential && !reviewed {
      tryEssential = true
      return
    }
    let a = Date()
    let b = minutes == 0 ? Timing.midnight(after: a) : a.addingTimeInterval(Double(minutes) * 60)
    let timing = Timing(start: a, end: b)
    if !timing.canMonitor && r.mode != .timer {
      shortSession = true
      return
    }
    let plan = Plan(timing: timing, rule: r)
    if model.save(plan) {
      model.completion = nil
      goalPlan = plan.id.uuidString
    }
  }
  var body: some View {
    ScrollView {
      VStack(alignment: .leading, spacing: 16) {
        if let run = model.book.active, let plan = model.book.current {
          let n = max(0, Int(ceil(run.slot.end.timeIntervalSince(now))))
          Landscape(
            kicker: "In session",
            number: String(format: "%02d:%02d:%02d", n / 3600, (n / 60) % 60, n % 60),
            detail: "Ends " + run.slot.end.formatted(date: .abbreviated, time: .shortened))
          if goalPlan == plan.id.uuidString && !goal.isEmpty { Text(goal).font(.title2.bold()) }
          Text(plan.rule.mode.rawValue).font(.headline)
          if plan.rule.mode == .timer {
            Text("Timer only. No restrictions.")
          } else if run.protected {
            Text("Screen Time restrictions requested.")
            DisclosureGroup("Review apps and exceptions") { TokenSummary(rule: plan.rule) }
          } else {
            Text("Blocking unavailable. Review Screen Time in Settings.").foregroundStyle(.orange)
          }
          if !plan.timing.weekly && plan.timing.duration <= 85500 {
            Button("Extend by 15 minutes") {
              var extended = plan
              extended.timing.end = extended.timing.end.addingTimeInterval(900)
              model.save(extended)
            }.buttonStyle(.bordered)
          }
          Button("End session") { confirmEnd = true }.buttonStyle(LargeButton())
          Button("Stop all restrictions", role: .destructive) { model.stopAll() }.padding(.vertical)
        } else {
          if let message = model.completion { Label(message, systemImage: "checkmark.circle") }
          Landscape(
            kicker: "Study time", number: length,
            detail: "Ends " + end.formatted(date: .abbreviated, time: .shortened))
          TextField("What are you working on?", text: $goal).textFieldStyle(.roundedBorder)
            .submitLabel(.done)
          LazyVGrid(columns: [GridItem(.adaptive(minimum: 85))], spacing: 8) {
            ForEach([15, 25, 45, 60, 90, 120], id: \.self) { m in choice(String(m) + " min", m) }
          }
          HStack {
            choice("Rest of today", 0)
            choice("24 hours", 1440)
            Button("Custom") { custom.toggle() }.frame(minHeight: 44)
          }
          if custom {
            Stepper("Minutes · " + String(minutes), value: $minutes, in: 1...1440).onAppear {
              if minutes == 0 { minutes = 25 }
            }
          }
          Button {
            showProfile = true
          } label: {
            HStack {
              Image(systemName: "shield.lefthalf.filled")
              VStack(alignment: .leading) {
                Text(model.rule.mode.rawValue).bold()
                Text(
                  model.rule.mode == .timer
                    ? "No blocking" : model.authorized ? "Review selection" : "Set up Screen Time"
                ).font(.caption)
              }
              Spacer()
              Image(systemName: "chevron.right")
            }.padding().background(.thinMaterial, in: RoundedRectangle(cornerRadius: 16))
          }
          Button(model.rule.mode == .timer ? "Start timer" : "Start session") { start() }
            .buttonStyle(LargeButton())
          if let next {
            Text("Next · " + next.formatted(date: .abbreviated, time: .shortened)).font(.footnote)
          }
          if let recent = model.book.history.first {
            Text("Last session · " + String(recent.minutes) + " min · " + recent.outcome).font(
              .footnote)
          }
          Button("Schedule exact start and end times") {
            exact = Plan(
              timing: Timing(
                start: now.addingTimeInterval(3600), end: now.addingTimeInterval(7200)),
              rule: model.rule)
          }.padding(.vertical, 8)
        }
      }.padding(20)
    }.background(scheme == .dark ? Color(UIColor.systemBackground) : Color.paper)
      .navigationTitle("Still Study").navigationBarTitleDisplayMode(.inline)
      .navigationDestination(isPresented: $showProfile) { ProfilePage(minutes: $minutes) }
      .navigationDestination(
        isPresented: Binding(get: { exact != nil }, set: { if !$0 { exact = nil } })
      ) { if let plan = exact { PlanEditor(initial: plan) } }
      .confirmationDialog(
        "End now? Future repeats will stay scheduled.", isPresented: $confirmEnd,
        titleVisibility: .visible
      ) {
        Button("End this session", role: .destructive) { model.end() }
      }
      .confirmationDialog(
        "Screen Time requires 15 minutes. Start without blocking?", isPresented: $shortSession,
        titleVisibility: .visible
      ) {
        Button("Timer only") { start(timer: true) }
      }
      .confirmationDialog(
        "Call setup is unverified. Review your exceptions and try a test call.",
        isPresented: $tryEssential, titleVisibility: .visible
      ) {
        Button("Review calls") { showProfile = true }
      }
  }
  func choice(_ text: String, _ value: Int) -> some View {
    Button {
      minutes = value
      custom = false
    } label: {
      Text(text).font(.subheadline.weight(.medium)).frame(maxWidth: .infinity, minHeight: 46)
        .foregroundStyle(minutes == value ? Color.paper : Color.primary)
        .background(
          minutes == value ? Color.pine : Color(UIColor.secondarySystemGroupedBackground),
          in: RoundedRectangle(cornerRadius: 13))
    }
  }
}
