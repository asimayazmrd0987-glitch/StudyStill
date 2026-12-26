import Combine
import DeviceActivity
import FamilyControls
import Foundation
import ManagedSettings
import UserNotifications

struct MonitorSpec: Equatable {
  let timing: Timing
  let weekday: Int?
  func schedule() -> DeviceActivitySchedule {
    var a = DateComponents()
    var b = DateComponents()
    if let d = weekday {
      a.weekday = d
      a.hour = timing.from / 60
      a.minute = timing.from % 60
      b.weekday = timing.to <= timing.from ? d % 7 + 1 : d
      b.hour = timing.to / 60
      b.minute = timing.to % 60
    } else {
      let keys: Set<Calendar.Component> = [.year, .month, .day, .hour, .minute, .second]
      let clock = Timing.local
      a = clock.dateComponents(keys, from: timing.start)
      b = clock.dateComponents(keys, from: timing.end)
      a.timeZone = clock.timeZone
      b.timeZone = clock.timeZone
    }
    return DeviceActivitySchedule(intervalStart: a, intervalEnd: b, repeats: weekday != nil)
  }
}

@MainActor final class Coordinator: ObservableObject {
  @Published var book = Book()
  @Published var alert: String?
  @Published var authorized = false
  @Published var rule: Rule {
    didSet { UserDefaults.standard.set(try? JSONEncoder().encode(rule), forKey: "profile") }
  }
  @Published var notices = UserDefaults.standard.bool(forKey: "notices")
  @Published var completion: String?
  private let monitor = DeviceActivityCenter()
  private let center = UNUserNotificationCenter.current()
  private var observation: AnyCancellable?
  init() {
    if let data = UserDefaults.standard.data(forKey: "profile"),
      let saved = try? JSONDecoder().decode(Rule.self, from: data)
    {
      rule = saved
    } else {
      rule = Rule()
    }
    observation = AuthorizationCenter.shared.$authorizationStatus.sink { [weak self] _ in
      Task { @MainActor in self?.refresh(repair: true) }
    }
  }
  func request() async {
    do { try await AuthorizationCenter.shared.requestAuthorization(for: .individual) } catch {
      alert =
        "Screen Time wasn't enabled. Timer only is still available. You can try again in Settings."
    }
    refresh(repair: true)
  }
  private func specs(_ plans: [Plan]) -> [DeviceActivityName: MonitorSpec] {
    var result = [DeviceActivityName: MonitorSpec]()
    for p in plans where p.enabled && p.rule.mode != .timer {
      for day in p.timing.weekly ? Array(p.timing.weekdays) : [0] {
        let name = DeviceActivityName("still." + p.id.uuidString + "." + String(day))
        result[name] = MonitorSpec(timing: p.timing, weekday: day == 0 ? nil : day)
      }
    }
    return result
  }
  private func install(_ plans: [Plan], repair: Bool = false) throws {
    let previous = specs(book.plans)
    let required = specs(plans)
    let existing = Set(monitor.activities.filter { $0.rawValue.hasPrefix("still.") })
    var changed = [DeviceActivityName]()
    do {
      for (name, spec) in required where !existing.contains(name) || previous[name] != spec {
        try monitor.startMonitoring(name, during: spec.schedule())
        changed.append(name)
      }
      if !repair {
        let original = book.plans
        book = try Shared.access(write: true) { db in
          let time = Date()
          let current = original.filter { $0.timing.weekly || $0.timing.end > time }
          guard current == db.plans.filter({ $0.timing.weekly || $0.timing.end > time }) else {
            throw SessionError.problem("The schedule changed. Reopen it and try again.")
          }
          db.plans = plans
        }
      }
    } catch {
      for name in changed {
        if let old = previous[name] {
          try? monitor.startMonitoring(name, during: old.schedule())
        } else {
          monitor.stopMonitoring([name])
        }
      }
      throw error
    }
    let stale = existing.subtracting(Set(required.keys))
    if !stale.isEmpty { monitor.stopMonitoring(Array(stale)) }
  }
  func refresh(repair: Bool = false) {
    let before = book.active
    authorized = AuthorizationCenter.shared.authorizationStatus == .approved
    do {
      let latest = try Shared.access()
      let now = Date()
      let plan = latest.plans.first { $0.occurrence(now) != nil }
      let changed =
        latest.active?.planID != plan?.id || latest.active?.slot != plan?.occurrence(now)
        || latest.active?.protected != plan.map({ authorized && $0.rule.mode != .timer })
      book = try (changed || repair) ? Shared.access(write: true) : latest
      if let before, before.slot.end <= now && before != book.active {
        completion = "Session finished"
      }
      if repair && authorized { try install(book.plans, repair: true) }
    } catch {
      Shared.store.clearAllSettings()
      book.active?.protected = false
      alert = "Blocking could not be verified. " + error.localizedDescription
    }
  }
  @discardableResult func save(_ plan: Plan) -> Bool {
    refresh()
    let now = Date()
    if plan.enabled {
      if plan.rule.mode != .timer && !authorized {
        alert = "Enable Screen Time or choose Timer only."
        return false
      }
      if let reason = plan.rule.problem {
        alert = reason
        return false
      }
      if !plan.timing.weekly
        && (plan.timing.end <= now || plan.timing.duration <= 0 || plan.timing.duration > 26 * 3600)
      {
        alert = "Choose a later end time within 26 hours."
        return false
      }
      if !plan.timing.canMonitor && plan.rule.mode != .timer {
        alert = "Select Timer only for less than 15 minutes."
        return false
      }
      if book.plans.contains(where: {
        $0.enabled && $0.id != plan.id && $0.timing.conflicts(plan.timing)
      }) {
        alert = "This overlaps another session. Choose a different time."
        return false
      }
    }
    var next = book.plans.filter { $0.id != plan.id }
    next.append(plan)
    do {
      if authorized {
        try install(next)
      } else {
        book = try Shared.access(write: true) { $0.plans = next }
      }
      updateNotifications()
      return true
    } catch {
      alert =
        "Could not register this schedule. Try fewer intervals or another time. "
        + error.localizedDescription
      return false
    }
  }
  func end() {
    guard let run = book.active else { return }
    do {
      book = try Shared.access(write: true) { db in
        if let i = db.plans.firstIndex(where: { $0.id == run.planID }) {
          if db.plans[i].timing.weekly {
            db.plans[i].skipped = run.slot.start
          } else {
            db.plans.remove(at: i)
          }
        }
      }
      cleanup()
    } catch { stopAll() }
  }
  func cleanup() {
    if authorized {
      let wanted = Set(specs(book.plans).keys)
      let obsolete = monitor.activities.filter {
        $0.rawValue.hasPrefix("still.") && !wanted.contains($0)
      }
      if !obsolete.isEmpty { monitor.stopMonitoring(obsolete) }
    }
    updateNotifications()
  }
  func stopAll() {
    do {
      book = try Shared.access(write: true) { db in
        db.plans.removeAll { !$0.timing.weekly }
        for i in db.plans.indices { db.plans[i].enabled = false }
      }
    } catch {
      alert =
        "Storage unavailable. Revoke Screen Time access in iPhone Settings to ensure restrictions end."
    }
    monitor.stopMonitoring()
    Shared.store.clearAllSettings()
    center.removeAllPendingNotificationRequests()
  }
  func change(_ edit: (inout Book) -> Void) {
    do {
      book = try Shared.access(write: true, edit)
      cleanup()
    } catch { alert = error.localizedDescription }
  }
  func notifications(_ wanted: Bool) async {
    if wanted {
      notices = (try? await center.requestAuthorization(options: [.alert, .sound])) == true
      if !notices { alert = "Allow notifications in iPhone Settings for session alerts." }
    } else {
      notices = false
    }
    UserDefaults.standard.set(notices, forKey: "notices")
    updateNotifications()
  }
  func updateNotifications() {
    center.removeAllPendingNotificationRequests()
    guard notices else { return }
    let now = Date()
    var ends: [Date] = []
    for p in book.plans where p.enabled {
      for s in p.timing.slots(around: now) where s.end > now && s.start != p.skipped {
        ends.append(s.end)
      }
    }
    for date in ends.sorted().prefix(60) {
      let text = UNMutableNotificationContent()
      text.title = "Session finished"
      text.body = "Take a moment to stretch."
      let trigger = UNTimeIntervalNotificationTrigger(
        timeInterval: max(1, date.timeIntervalSinceNow), repeats: false)
      center.add(
        UNNotificationRequest(identifier: UUID().uuidString, content: text, trigger: trigger),
        withCompletionHandler: nil)
    }
  }
}
