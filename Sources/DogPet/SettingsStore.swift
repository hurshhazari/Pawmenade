import DogPetCore
import Foundation

/// Holds the settings, saves every change and tells the app about it.
final class SettingsStore: ObservableObject {
    var onChange: () -> Void = {}

    /// The pet on screen now. It starts as the default pet and isn't saved.
    @Published var pet = PetProfile.misty {
        didSet { if pet != oldValue { onChange() } }
    }

    init() { pet = settings.defaultPet }

    @Published var settings = AppSettings(from: .standard) {
        didSet {
            guard settings != oldValue else { return }
            settings.save(to: .standard)
            onChange()
        }
    }
}
