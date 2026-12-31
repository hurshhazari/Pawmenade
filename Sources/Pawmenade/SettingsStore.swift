import Foundation
import PawmenadeCore

/// Holds the settings, saves every change and tells the app about it.
final class SettingsStore: ObservableObject {
    var onChange: () -> Void = {}

    /// The pets on screen now. They start as the default pets and aren't saved.
    @Published var pets = [PetProfile.misty] {
        didSet { if pets != oldValue { onChange() } }
    }

    func use(_ preset: Preset) {
        settings.use(preset)
        pets = preset.lineUp
    }

    init() { pets = settings.defaultPets }

    @Published var settings = AppSettings(from: .standard) {
        didSet {
            guard settings != oldValue else { return }
            settings.save(to: .standard)
            onChange()
        }
    }
}
