import AppKit
import PawmenadeCore
import SwiftUI

struct SettingsView: View {
    @ObservedObject var store: SettingsStore

    var body: some View {
        Form {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(80), alignment: .leading), count: 3), alignment: .leading) {
                ForEach(PetProfile.all) { pet in
                    Toggle(pet.name, isOn: Binding(get: { store.pets.contains(pet) },
                                                   set: { _ in store.pets = pet.toggled(in: store.pets) }))
                        .disabled(!pet.canToggle(in: store.pets))
                }
            }
            .fixedSize()
            note("Choose one to three pets.")
            Button("Make Default") { store.settings.defaultPets = store.pets }
                .disabled(store.settings.defaultPets == store.pets)
            note("Pawmenade opens with \(PetProfile.names(of: store.settings.defaultPets)).")

            Divider().padding(.vertical, 6)

            Picker("Size:", selection: $store.settings.size) {
                Text("Small").tag(AppSettings.Size.small)
                Text("Medium").tag(AppSettings.Size.medium)
                Text("Large").tag(AppSettings.Size.large)
            }
            Picker("Walking speed:", selection: $store.settings.speed) {
                Text("Slow").tag(AppSettings.Speed.slow)
                Text("Normal").tag(AppSettings.Speed.normal)
                Text("Fast").tag(AppSettings.Speed.fast)
            }
            Toggle("Walk between screens", isOn: $store.settings.walksBetweenScreens)
            note("Works where your screens meet side by side. You can always drag a pet to another screen.")
            Toggle("Playful surprises", isOn: $store.settings.hasSurprises)
            note("Now and then, your pets race about, meet each other or get into mischief. Never during focus.")

            Divider().padding(.vertical, 6)

            Stepper("Focus: \(store.settings.focusMinutes) min",
                    value: $store.settings.focusMinutes, in: AppSettings.focusRange, step: 5)
            Stepper("Break: \(store.settings.breakMinutes) min",
                    value: $store.settings.breakMinutes, in: AppSettings.breakRange)
            note("Changes apply from the next focus session or break.")
            Toggle("Mute sounds", isOn: $store.settings.isMuted)

            Divider().padding(.vertical, 6)

            Stepper("Dock width: \(store.settings.dockWidthAdjustment, specifier: "%+d") points",
                    value: $store.settings.dockWidthAdjustment, in: AppSettings.dockAdjustmentRange, step: 10)
            note("Raise this if your pets stop short of the Dock's ends. Lower it if they walk past them.")

            Divider().padding(.vertical, 6)

            if #available(macOS 13, *) {
                LoginToggle()
            } else {
                Toggle("Open at login", isOn: .constant(false)).disabled(true)
                note("Needs macOS 13. On this Mac, add Pawmenade in System Preferences > Users & Groups > Login Items.")
            }
        }
        .pickerStyle(.segmented)
        .padding(20)
        .frame(width: 460)
        .fixedSize()
    }
}

private func note(_ text: String) -> some View {
    Text(text)
        .font(.caption)
        .foregroundColor(.secondary)
        .frame(maxWidth: 250, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
}

@available(macOS 13, *)
private struct LoginToggle: View {
    @State private var isEnabled = LoginItem.isEnabled
    @State private var message = LoginToggle.approvalMessage

    private static var approvalMessage: String {
        LoginItem.needsApproval ? "Allow Pawmenade in System Settings > General > Login Items." : ""
    }

    var body: some View {
        Toggle("Open at login", isOn: Binding(get: { isEnabled }, set: change))
            .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                refresh()
            }
        if !message.isEmpty { note(message) }
    }

    private func change(to enabled: Bool) {
        do {
            try LoginItem.set(enabled)
            refresh()
        } catch {
            refresh()
            if message.isEmpty { message = "Couldn't change this: \(error.localizedDescription)" }
        }
    }

    private func refresh() {
        isEnabled = LoginItem.isEnabled
        message = Self.approvalMessage
    }
}
