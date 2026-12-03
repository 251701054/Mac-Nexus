import SwiftUI
import AppKit
import Combine
import ServiceManagement

@MainActor final class NexusState: ObservableObject {
    @Published var selection: NexusModule = .island
    @Published var profile: PowerProfile = .balanced {
        didSet {
            UserDefaults.standard.set(profile.rawValue, forKey: "powerProfile")
            power.profile = profile
            restartMonitoring()
        }
    }
    @Published var startupStatus = ""

    let preferences = NotchPreferences()
    let power = PowerGovernor()
    lazy var notchMachine = NotchStateMachine(preferences: preferences)
    let notchRouter = NotchModuleRouter()

    let shelf = ShelfStore()
    let clipboard = ClipboardStore.shared
    let media = MediaStore()
<<<<<<< HEAD
    let ai = AIStore()
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    let face = FaceStore()
    let system = SystemStore()
    let windows = WindowStore()
    let files = FilesStore()
<<<<<<< HEAD
    let terminal = TerminalStore()
=======
>>>>>>> ccd1940 (Mac Nexus - Latest features and UI improvements)
    let island = IslandController()

    private var timer: AnyCancellable?
    private var cancellables = Set<AnyCancellable>()
    private var started = false

    init() {
        let savedProfile = PowerProfile(rawValue: UserDefaults.standard.string(forKey: "powerProfile") ?? "") ?? .balanced
        self.profile = savedProfile
        self.power.profile = savedProfile
        bindModules()
        restartMonitoring()
    }

    func startUtilityLifecycle() {
        guard !started else { return }
        started = true
        applyDockVisibility(preferences.showDockIcon)
        island.start(state: self)
        media.setBackgroundPolling(
            enabled: power.allowsBackgroundMediaPolling,
            interval: max(3.0, power.effectiveMonitoringInterval)
        )
    }

    func applyDockVisibility(_ visible: Bool) {
        guard NSApp != nil else { return }
        NSApp.setActivationPolicy(visible ? .regular : .accessory)
    }

    func applyLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
                startupStatus = "Registered for launch at login."
            } else {
                try SMAppService.mainApp.unregister()
                startupStatus = "Removed from login items."
            }
        } catch {
            startupStatus = "Login item update requires signed .app bundle: \(error.localizedDescription)"
        }
    }

    private func bindModules() {
        preferences.$showDockIcon
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] show in self?.applyDockVisibility(show) }
            .store(in: &cancellables)

        preferences.$launchAtLogin
            .dropFirst()
            .receive(on: RunLoop.main)
            .sink { [weak self] enabled in self?.applyLaunchAtLogin(enabled) }
            .store(in: &cancellables)

        media.$sessions
            .receive(on: RunLoop.main)
            .sink { [weak self] sessions in
                guard let self else { return }
                let playing = sessions.filter(\.isPlaying)
                if let first = playing.first {
                    self.notchMachine.setLiveActivity(.media(title: first.title, activeCount: playing.count))
                } else if !self.face.cameraRunning {
                    self.notchMachine.setLiveActivity(nil)
                }
            }
            .store(in: &cancellables)

        face.$cameraRunning
            .receive(on: RunLoop.main)
            .sink { [weak self] running in
                guard let self else { return }
                if running {
                    self.notchMachine.setLiveActivity(.faceCamera(status: "Camera active"))
                } else if !self.media.sessions.contains(where: \.isPlaying) {
                    self.notchMachine.setLiveActivity(nil)
                }
            }
            .store(in: &cancellables)

        shelf.$isSharingPickerOpen
            .receive(on: RunLoop.main)
            .sink { [weak self] open in
                self?.notchMachine.isSharingPickerOpen = open
                if !open { self?.notchMachine.scheduleAutoCollapseIfAllowed() }
            }
            .store(in: &cancellables)

        notchRouter.$destination
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                guard let self else { return }
                self.notchMachine.isTextInputActive = self.notchRouter.requiresKeyboardInput
            }
            .store(in: &cancellables)

        power.events
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                self?.restartMonitoring()
            }
            .store(in: &cancellables)
    }

    private func restartMonitoring() {
        timer?.cancel()
        system.refresh()
        let interval = power.effectiveMonitoringInterval
        timer = Timer.publish(every: interval, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.system.refresh()
            }
        if started {
            media.setBackgroundPolling(
                enabled: power.allowsBackgroundMediaPolling,
                interval: max(3.0, interval)
            )
        }
    }
}

