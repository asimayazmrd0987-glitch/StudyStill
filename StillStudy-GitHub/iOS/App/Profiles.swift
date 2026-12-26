import FamilyControls
import ManagedSettings
import SwiftUI

struct TokenSummary: View {
  let rule: Rule
  var body: some View {
    let s = rule.selection
    Text(rule.mode == .essential ? "Allowed exceptions" : "Selected for pause").font(.caption)
    ForEach(Array(s.applicationTokens), id: \.self) { token in Label(token) }
    ForEach(Array(s.categoryTokens), id: \.self) { token in Label(token) }
    if rule.blockWeb { ForEach(Array(s.webDomainTokens), id: \.self) { token in Label(token) } }
  }
}
struct CallsGuide: View {
  @AppStorage("checked") var reviewed = false
  var body: some View {
    Section("Stay reachable") {
      Text(
        "Keep Phone available. Add it if selectable, along with medical, transit and authentication apps you depend on. System features may remain accessible."
      )
      Text(
        "In iPhone Settings → Focus, create Study. Under People, allow calls from Everyone or Favorites. Allowing people to notify you may also allow their messages."
      )
      Text(
        "Under Apps, review allowed notifications, time-sensitive alerts and intelligent breakthrough. Check Silent Mode, volume, repeated calls, unknown callers and Emergency Bypass."
      )
      Text(
        "Turn Focus on in Control Center or schedule it in Settings. Still Study cannot change or verify those settings."
      )
      Text(
        "Keep WhatsApp or other internet call apps available if needed. Their chats may remain available too. Test incoming and outgoing calls with a trusted person. Never use emergency services for a test."
      )
      Toggle("I reviewed my setup", isOn: $reviewed)
      Text("Self-reported only. Calls cannot be guaranteed.").font(.footnote)
    }
  }
}
struct RuleFields: View {
  @EnvironmentObject var model: Coordinator
  @Binding var rule: Rule
  @State var picking = false
  var body: some View {
    Section("Focus profile") {
      Picker("Mode", selection: $rule.mode) {
        ForEach(Mode.allCases, id: \.self) { mode in Text(mode.rawValue).tag(mode) }
      }.onChange(of: rule.mode) { _, _ in rule.selection = FamilyActivitySelection() }
      if rule.mode != .timer {
        if !model.authorized {
          Text("App pause is unavailable. Authorize Screen Time to select apps, or use Timer only.")
          Button("Allow Screen Time") { Task { await model.request() } }
        } else {
          Text(
            rule.mode == .study
              ? "Choose distracting apps and categories. Categories can cover more than expected. Select websites separately."
              : "Cover all eligible app categories. Choose individual apps to keep available. This is not a calls-only lock."
          )
          Button(rule.mode == .study ? "Choose distractions" : "Choose apps to keep") {
            picking = true
          }
          .familyActivityPicker(isPresented: $picking, selection: $rule.selection)
          Toggle(
            rule.mode == .study
              ? "Include selected sites and web categories" : "Shield supported web categories",
            isOn: $rule.blockWeb)
          TokenSummary(rule: rule)
          if let issue = rule.problem { Text(issue).foregroundStyle(.orange) }
        }
      } else {
        Text("A countdown without app restrictions.")
      }
    }
    if rule.mode == .essential { CallsGuide() }
  }
}
struct ProfilePage: View {
  @EnvironmentObject var model: Coordinator
  @Environment(\.dismiss) var dismiss
  @Binding var minutes: Int
  var body: some View {
    Form {
      RuleFields(rule: $model.rule)
      if model.rule.mode == .essential {
        Button("Set a 15-minute practice session") {
          minutes = 15
          dismiss()
        }
        Text("Tap Start session on Today when ready. You can end it immediately.")
      }
      Button("Done") { dismiss() }
    }.navigationTitle("Profile")
  }
}
struct Preferences: View {
  @EnvironmentObject var model: Coordinator
  @AppStorage("minutes") var minutes = 25
  @AppStorage("goal") var goal = ""
  @AppStorage("checked") var reviewed = false
  @State var deleting = false
  var body: some View {
    Form {
      Section("Access") {
        Text(model.authorized ? "Screen Time authorized" : "Screen Time unavailable")
        if !model.authorized { Button("Request access") { Task { await model.request() } } }
        NavigationLink("Focus profile") { ProfilePage(minutes: $minutes) }
        NavigationLink("Calls and notifications") {
          Form { CallsGuide() }.navigationTitle("Study Focus")
        }
        Button("Stop all restrictions", role: .destructive) { model.stopAll() }
        Text(
          "To revoke access, open iPhone Settings → Screen Time and review apps with Screen Time access."
        ).font(.footnote)
      }
      Section("On this iPhone") {
        Toggle(
          "Session-end alerts",
          isOn: Binding(get: { model.notices }, set: { v in Task { await model.notifications(v) } })
        )
        Toggle(
          "Keep last 50 records",
          isOn: Binding(
            get: { model.book.keepHistory }, set: { v in model.change { $0.keepHistory = v } }))
        Text(
          "Records show session duration, not proven study time. Some unattended sessions may be absent."
        ).font(.caption)
        ForEach(model.book.history) { item in
          VStack(alignment: .leading) {
            Text(item.outcome + " · " + String(item.minutes) + " min")
            Text(item.end.formatted()).font(.caption)
          }
        }
        Button("Clear history", role: .destructive) { model.change { $0.history = [] } }
      }
      Section("Privacy") {
        Text(
          "No account, analytics or advertising. Selections, plans and session records stay in app storage shared with our Screen Time extensions. Your intention is stored in this app. Apple manages Screen Time and notification delivery."
        )
        Button("Erase plans and personal data", role: .destructive) { deleting = true }
      }
    }.navigationTitle("Settings")
      .confirmationDialog("Erase your data and stop all sessions?", isPresented: $deleting) {
        Button("Erase all", role: .destructive) {
          model.stopAll()
          model.change { $0 = Book() }
          model.rule = Rule()
          goal = ""
          reviewed = false
          minutes = 25
          Task { await model.notifications(false) }
        }
      }
  }
}
