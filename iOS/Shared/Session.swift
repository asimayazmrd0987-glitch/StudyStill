import Darwin
import FamilyControls
import Foundation
import ManagedSettings

enum Mode: String, Codable, CaseIterable {
  case study = "Study"
  case essential = "Calls & Essentials"
  case timer = "Timer only"
}
struct Rule: Codable, Equatable {
  var mode: Mode = .study
  var selection = FamilyActivitySelection()
  var blockWeb = true
  var problem: String? {
    let s = selection
    if mode == .timer { return nil }
    if max(s.applicationTokens.count, s.categoryTokens.count, s.webDomainTokens.count) > 50 {
      return "Select at most 50 items of each kind."
    }
    if mode == .essential && (!s.categoryTokens.isEmpty || !s.webDomainTokens.isEmpty) {
      return "Choose individual apps as exceptions. Remove categories and websites."
    }
    if mode == .study && s.applicationTokens.isEmpty && s.categoryTokens.isEmpty
      && (!blockWeb || s.webDomainTokens.isEmpty)
    {
      return "Choose at least one app, category or enabled website first."
    }
    return nil
  }
}
struct Plan: Codable, Equatable, Identifiable {
  var id = UUID()
  var timing = Timing()
  var rule = Rule()
  var enabled = true
  var skipped: Date?
  func occurrence(_ now: Date) -> Slot? {
    guard enabled else { return nil }
    return timing.slots(around: now).first { $0.contains(now) && $0.start != skipped }
  }
  func next(_ now: Date) -> Date? {
    guard enabled else { return nil }
    return timing.slots(around: now).first { $0.end > now && $0.start != skipped }?.start
  }
}
struct Run: Codable, Equatable {
  let planID: UUID
  let slot: Slot
  var protected: Bool
}
struct Record: Codable, Identifiable {
  var id = UUID()
  var end: Date
  var minutes: Int
  var outcome: String
}
struct Book: Codable {
  var version = 1
  var plans: [Plan] = []
  var active: Run?
  var keepHistory = true
  var history: [Record] = []
  var current: Plan? { plans.first { $0.id == active?.planID } }
  mutating func reconcile(at now: Date, authorized: Bool) {
    let new = plans.first { $0.occurrence(now) != nil }
    let slot = new?.occurrence(now)
    if let old = active, keepHistory, old.planID != new?.id || old.slot.start != slot?.start {
      let end = min(old.slot.end, now)
      history.insert(
        Record(
          end: end, minutes: max(0, Int(end.timeIntervalSince(old.slot.start) / 60)),
          outcome: end >= old.slot.end ? "Finished" : "Ended early"), at: 0)
      history = Array(history.prefix(50))
    }
    if let new, let slot {
      active = Run(planID: new.id, slot: slot, protected: authorized && new.rule.mode != .timer)
    } else {
      active = nil
    }
    plans.removeAll { !$0.timing.weekly && $0.timing.end <= now }
  }
}

enum SessionError: LocalizedError {
  case problem(String)
  var errorDescription: String? {
    switch self {
    case .problem(let message): return message
    }
  }
}

enum Shared {
  static let store = ManagedSettingsStore(named: ManagedSettingsStore.Name("still.focus"))
  // Short, serialized read-modify-write operations shared by host and monitor.
  // Never call DeviceActivityCenter under this lock. Monitoring can start a callback immediately.
  static func access(write: Bool = false, _ update: (inout Book) throws -> Void = { _ in }) throws
    -> Book
  {
    guard let group = Bundle.main.object(forInfoDictionaryKey: "StillGroup") as? String,
      let directory = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group)
    else {
      throw SessionError.problem(
        "The shared App Group is unavailable. Check signing on all four targets.")
    }
    let fd = open(directory.appendingPathComponent("session.lock").path, O_CREAT | O_RDWR, 0o600)
    guard fd >= 0 else { throw SessionError.problem("Cannot open shared storage.") }
    defer { close(fd) }
    guard flock(fd, LOCK_EX) == 0 else {
      throw SessionError.problem("The session could not be locked.")
    }
    defer { flock(fd, LOCK_UN) }
    let url = directory.appendingPathComponent("sessions.json")
    var book = Book()
    if FileManager.default.fileExists(atPath: url.path) {
      book = try JSONDecoder().decode(Book.self, from: Data(contentsOf: url))
      guard book.version == 1 else {
        throw SessionError.problem("Update Still Study to read these sessions.")
      }
    }
    if write {
      try update(&book)
      book.reconcile(
        at: Date(), authorized: AuthorizationCenter.shared.authorizationStatus == .approved)
      try JSONEncoder().encode(book).write(
        to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
      apply(book)
    }
    return book
  }
  static func apply(_ book: Book) {
    guard book.active?.protected == true, let rule = book.current?.rule else {
      store.clearAllSettings()
      return
    }
    let s = rule.selection
    if rule.mode == .essential {
      store.shield.applications = nil
      store.shield.applicationCategories = .all(except: s.applicationTokens)
      store.shield.webDomains = nil
      store.shield.webDomainCategories = rule.blockWeb ? .all() : nil
    } else {
      store.shield.applications = s.applicationTokens.isEmpty ? nil : s.applicationTokens
      store.shield.applicationCategories =
        s.categoryTokens.isEmpty ? nil : .specific(s.categoryTokens)
      store.shield.webDomains =
        rule.blockWeb && !s.webDomainTokens.isEmpty ? s.webDomainTokens : nil
      store.shield.webDomainCategories =
        rule.blockWeb && !s.categoryTokens.isEmpty ? .specific(s.categoryTokens) : nil
    }
  }
}
