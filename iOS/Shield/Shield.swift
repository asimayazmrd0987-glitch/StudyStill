import ManagedSettings
import ManagedSettingsUI
import UIKit

final class Shield: ShieldConfigurationDataSource {
  private var face: ShieldConfiguration {
    var subtitle = "Open Still Study to manage your session."
    if let book = try? Shared.access(), let run = book.active, run.slot.contains(Date()) {
      subtitle =
        "Studying until " + run.slot.end.formatted(date: .omitted, time: .shortened) + ". "
        + subtitle
    }
    return ShieldConfiguration(
      backgroundBlurStyle: nil,
      backgroundColor: UIColor(red: 0.07, green: 0.24, blue: 0.21, alpha: 1),
      icon: UIImage(systemName: "book.closed.fill")?.withTintColor(
        .systemYellow, renderingMode: .alwaysOriginal),
      title: .init(text: "This can wait.", color: .white),
      subtitle: .init(text: subtitle, color: .white),
      primaryButtonLabel: .init(text: "Close", color: .black), primaryButtonBackgroundColor: .white)
  }
  override func configuration(shielding application: Application) -> ShieldConfiguration { face }
  override func configuration(shielding application: Application, in category: ActivityCategory)
    -> ShieldConfiguration
  { face }
  override func configuration(shielding webDomain: WebDomain) -> ShieldConfiguration { face }
  override func configuration(shielding webDomain: WebDomain, in category: ActivityCategory)
    -> ShieldConfiguration
  { face }
}
