import DeviceActivity
import ManagedSettings

final class Monitor: DeviceActivityMonitor {
  private func refresh() {
    do { _ = try Shared.access(write: true) } catch { Shared.store.clearAllSettings() }
  }
  override func intervalDidStart(for activity: DeviceActivityName) {
    super.intervalDidStart(for: activity)
    refresh()
  }
  override func intervalDidEnd(for activity: DeviceActivityName) {
    super.intervalDidEnd(for: activity)
    refresh()
  }
}
