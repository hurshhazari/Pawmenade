import DogPetCore
import Foundation

/// Holds the settings, saves every change and tells the app about it.
final class SettingsStore: ObservableObject {
    var onChange: () -> Void = {}

    @Published var settings = AppSettings(from: .standard) {
        didSet {
            guard settings != oldValue else { return }
            settings.save(to: .standard)
            onChange()
        }
    }
}
