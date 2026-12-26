import SwiftUI

struct ScheduleView: View {
  @EnvironmentObject var model: Coordinator
  @Binding var tab: Int
  func fresh(_ weekly: Bool) -> Plan {
    let a = Date().addingTimeInterval(3600)
    return Plan(
      timing: Timing(
        start: a, end: a.addingTimeInterval(3600), weekdays: weekly ? [2, 3, 4, 5, 6] : []),
      rule: model.rule)
  }
  var body: some View {
    List {
      Section {
        NavigationLink("Schedule a session") { PlanEditor(initial: fresh(false)) }
        NavigationLink("Repeat weekly") { PlanEditor(initial: fresh(true)) }
      } footer: {
        Text(
          "Each plan keeps a copy of its profile. Changes here apply to future occurrences of that plan."
        )
      }
      ForEach(model.book.plans) { plan in
        Section {
          Text(plan.rule.mode.rawValue).font(.headline)
          Text(plan.timing.summary)
          if let n = plan.next(Date()), n > Date() {
            Text("Next · " + n.formatted()).font(.caption)
          }
          if model.book.active?.planID == plan.id {
            Button("View active session") { tab = 0 }
          } else {
            Toggle(
              "Enabled",
              isOn: Binding(
                get: { plan.enabled },
                set: { on in
                  var copy = plan
                  copy.enabled = on
                  model.save(copy)
                }))
            NavigationLink("Edit") { PlanEditor(initial: plan) }
            Button("Delete", role: .destructive) {
              model.change { db in db.plans.removeAll { $0.id == plan.id } }
            }
          }
        }
      }
    }.navigationTitle("Schedule")
  }
}

extension Timing {
  static func wall(_ minute: Int) -> Date {
    let c = Timing.local
    return c.date(bySettingHour: minute / 60, minute: minute % 60, second: 0, of: Date()) ?? Date()
  }
  var summary: String {
    if !weekly { return start.formatted() + " – " + end.formatted() }
    let labels = Timing.local.shortWeekdaySymbols
    return weekdays.sorted().map { labels[$0 - 1] }.joined(separator: ", ") + " · "
      + Self.wall(from).formatted(date: .omitted, time: .shortened) + " – "
      + Self.wall(to).formatted(date: .omitted, time: .shortened) + (to <= from ? " next day" : "")
  }
}
struct PlanEditor: View {
  @EnvironmentObject var model: Coordinator
  @Environment(\.dismiss) var dismiss
  @AppStorage("checked") var reviewed = false
  @State var draft: Plan
  let weekly: Bool
  init(initial: Plan) {
    _draft = State(initialValue: initial)
    weekly = initial.timing.weekly
  }
  func clock(_ k: WritableKeyPath<Timing, Int>) -> Binding<Date> {
    Binding(
      get: { Timing.wall(draft.timing[keyPath: k]) },
      set: { date in
        let parts = Timing.local.dateComponents([.hour, .minute], from: date)
        draft.timing[keyPath: k] = (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
      })
  }
  var body: some View {
    Form {
      if weekly {
        Section("Days") {
          ForEach(1...7, id: \.self) { day in
            Toggle(
              Timing.local.weekdaySymbols[day - 1],
              isOn: Binding(
                get: { draft.timing.weekdays.contains(day) },
                set: { v in
                  if v {
                    draft.timing.weekdays.insert(day)
                  } else {
                    draft.timing.weekdays.remove(day)
                  }
                }))
          }
          DatePicker("Start", selection: clock(\.from), displayedComponents: .hourAndMinute)
          DatePicker("End", selection: clock(\.to), displayedComponents: .hourAndMinute)
          Text("Equal times mean a full day. An earlier end runs overnight.").font(.caption)
        }
      } else {
        Section("One session") {
          DatePicker("Start", selection: $draft.timing.start)
          DatePicker("End", selection: $draft.timing.end)
        }
      }
      RuleFields(rule: $draft.rule)
      Section {
        if !weekly || !draft.timing.weekdays.isEmpty { Text(draft.timing.summary) }
        Button("Save schedule") {
          if weekly && draft.timing.weekdays.isEmpty {
            model.alert = "Select a weekday."
            return
          }
          if !weekly && draft.timing.start < Date().addingTimeInterval(-60) {
            model.alert = "Choose a future start time."
            return
          }
          if draft.rule.mode == .essential && !reviewed {
            model.alert = "Review your call setup first."
            return
          }
          if model.book.active?.planID == draft.id {
            model.alert = "End the active session before editing."
            return
          }
          if model.save(draft) { dismiss() }
        }
      }
    }.navigationTitle(weekly ? "Weekly plan" : "One session")
  }
}
