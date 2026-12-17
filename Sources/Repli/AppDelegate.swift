import AppKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let isSmokeTest: Bool
    private let settings: AppSettings
    private var statusBar: StatusBarController?
    private var setupController: SetupWindowController?
    private var observers: [NSObjectProtocol] = []
    private var workspaceObservers: [NSObjectProtocol] = []
    private var startupTask: DispatchWorkItem?

    init(isSmokeTest: Bool) {
        self.isSmokeTest = isSmokeTest
        if isSmokeTest {
            // La validation n'écrit pas dans les préférences de l'utilisateur.
            settings = AppSettings(defaults: UserDefaults(suiteName: "Repli.SmokeTest")!)
        } else {
            settings = AppSettings()
        }
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        configureApplicationMenu()
        let controller = StatusBarController(settings: settings, restorePositions: !isSmokeTest)
        statusBar = controller
        controller.onShowSetup = { [weak self] in self?.showSetup() }
        controller.onError = { [weak self] error in self?.presentError(error) }

        if isSmokeTest {
            runSmokeTest()
            return
        }
        observeDisplayChanges()

        if !settings.completedSetup {
            showSetup()
        } else if settings.shouldCollapseOnLaunch {
            // Un seul délai au lancement, pour laisser AppKit restaurer les positions.
            let task = DispatchWorkItem { [weak self] in
                guard let self, self.setupController == nil else { return }
                self.statusBar?.collapse(reportError: false)
            }
            startupTask = task
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8, execute: task)
        }
    }

    func applicationShouldHandleReopen(
        _ sender: NSApplication,
        hasVisibleWindows flag: Bool
    ) -> Bool {
        showSetup()
        return false
    }

    func applicationWillTerminate(_ notification: Notification) {
        startupTask?.cancel()
        statusBar?.removeItems()
        observers.forEach(NotificationCenter.default.removeObserver)
        workspaceObservers.forEach(NSWorkspace.shared.notificationCenter.removeObserver)
    }

    @objc private func showSetup() {
        startupTask?.cancel()
        statusBar?.reveal()
        if let setupController {
            setupController.present()
            return
        }
        let controller = SetupWindowController(settings: settings)
        controller.onComplete = { [weak self] in
            guard let self, self.statusBar?.collapse() == true else { return false }
            self.settings.completedSetup = true
            return true
        }
        controller.onClose = { [weak self] in
            DispatchQueue.main.async { self?.setupController = nil }
        }
        setupController = controller
        controller.present()
    }

    private func presentError(_ error: Error) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = error.localizedDescription
        alert.informativeText = (error as? LocalizedError)?.recoverySuggestion
            ?? "Tu peux réessayer depuis le menu de Repli."
        alert.addButton(withTitle: "Compris")
        if let window = setupController?.window, window.isVisible {
            alert.beginSheetModal(for: window)
        } else {
            alert.runModal()
        }
    }

    private func observeDisplayChanges() {
        // Pas de polling, de raccourci global ni de surveillance des autres apps.
        // Après un changement d'écran ou une veille, révéler évite toute icône bloquée.
        observers.append(NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.startupTask?.cancel()
                self?.statusBar?.reveal()
            }
        })
        workspaceObservers.append(NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.startupTask?.cancel()
                self?.statusBar?.reveal()
            }
        })
    }

    private func configureApplicationMenu() {
        let menu = NSMenu()
        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        let help = NSMenuItem(
            title: "Organiser les icônes…",
            action: #selector(showSetup),
            keyEquivalent: ","
        )
        help.target = self
        appMenu.addItem(help)
        appMenu.addItem(.separator())
        appMenu.addItem(NSMenuItem(
            title: "Quitter Repli",
            action: #selector(NSApplication.terminate(_:)),
            keyEquivalent: "q"
        ))
        appItem.submenu = appMenu
        menu.addItem(appItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Fenêtre")
        windowMenu.addItem(NSMenuItem(
            title: "Fermer",
            action: #selector(NSWindow.performClose(_:)),
            keyEquivalent: "w"
        ))
        windowItem.submenu = windowMenu
        menu.addItem(windowItem)
        NSApp.mainMenu = menu
    }

    private func runSmokeTest() {
        Task { @MainActor [weak self] in
            guard let self, let statusBar = self.statusBar else { exit(1) }
            do {
                try await SmokeTest.run(statusBar: statusBar, settings: self.settings)
                print("SMOKE TEST OK : barre de menus, masquage, restauration, menu et fenêtre.")
                NSApp.terminate(nil)
            } catch {
                fputs("SMOKE TEST ÉCHOUÉ : \(error.localizedDescription)\n", stderr)
                statusBar.removeItems()
                exit(1)
            }
        }
    }
}
