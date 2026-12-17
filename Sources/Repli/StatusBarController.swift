import AppKit
import ServiceManagement

enum RepliError: LocalizedError {
    case misplacedDivider
    case installForLogin

    var errorDescription: String? {
        switch self {
        case .misplacedDivider:
            return "Le séparateur doit être à gauche du bouton de Repli."
        case .installForLogin:
            return "Déplace d’abord Repli dans le dossier Applications."
        }
    }

    var recoverySuggestion: String? {
        switch self {
        case .misplacedDivider:
            return """
                Maintiens la touche ⌘ et glisse le séparateur │ à gauche du chevron de Repli. \
                Place ensuite les icônes à cacher à gauche du séparateur.
                """
        case .installForLogin:
            return """
                Quitte Repli, déplace Repli.app dans Applications, puis rouvre l’app. \
                Tu pourras ensuite activer son démarrage à l’ouverture de session.
                """
        }
    }
}

@MainActor
final class StatusBarController: NSObject, NSMenuDelegate {
    private let settings: AppSettings
    private let controlItem: NSStatusItem
    private let dividerItem: NSStatusItem
    private let dividerImage = BrandArtwork.dividerIcon()
    private(set) var state = MenuBarState()
    private(set) var optionsMenu = NSMenu()

    var onShowSetup: (() -> Void)?
    var onError: ((Error) -> Void)?

    init(settings: AppSettings, restorePositions: Bool = true) {
        self.settings = settings

        // Les nouveaux éléments apparaissent à gauche des précédents.
        controlItem = NSStatusBar.system.statusItem(withLength: 28)
        dividerItem = NSStatusBar.system.statusItem(
            withLength: MenuBarState.expandedLength
        )
        super.init()

        if restorePositions {
            controlItem.autosaveName = "Repli.Control"
            dividerItem.autosaveName = "Repli.Divider"
        }
        // Sans removalAllowed : un glisser accidentel ne supprime pas le bouton.
        controlItem.behavior = []
        dividerItem.behavior = []

        for item in [controlItem, dividerItem] {
            item.button?.target = self
            item.button?.sendAction(on: [.leftMouseUp, .rightMouseUp])
        }
        controlItem.button?.action = #selector(controlClicked)
        dividerItem.button?.action = #selector(dividerClicked)
        dividerItem.button?.image = dividerImage
        dividerItem.button?.setAccessibilityLabel("Séparateur des icônes à masquer")
        dividerItem.button?.toolTip = """
            Icônes à cacher à gauche de cette ligne
            ⌘ + glisser pour organiser · Clic pour masquer
            """
        optionsMenu.delegate = self
        updateControl()
    }

    @discardableResult
    func collapse(reportError: Bool = true) -> Bool {
        guard !state.isCollapsed else { return true }
        guard dividerIsSafelyPositioned else {
            if reportError { onError?(RepliError.misplacedDivider) }
            return false
        }

        state.collapse()
        dividerItem.button?.image = nil
        // Le séparateur s'étend vers la gauche et pousse les icônes hors écran.
        // Les processus des autres apps ne sont jamais modifiés.
        dividerItem.length = state.dividerLength
        updateControl()
        return true
    }

    func reveal() {
        state.reveal()
        dividerItem.length = state.dividerLength
        dividerItem.button?.image = dividerImage
        updateControl()
    }

    func removeItems() {
        reveal()
        NSStatusBar.system.removeStatusItem(dividerItem)
        NSStatusBar.system.removeStatusItem(controlItem)
    }

    private var dividerIsSafelyPositioned: Bool {
        guard
            let dividerWindow = dividerItem.button?.window,
            let controlWindow = controlItem.button?.window,
            let dividerScreen = dividerWindow.screen,
            let controlScreen = controlWindow.screen
        else {
            return false
        }
        return MenuBarState.canCollapse(
            dividerMaxX: dividerWindow.frame.maxX,
            controlMinX: controlWindow.frame.minX,
            onSameScreen: dividerScreen == controlScreen
        )
    }

    private func updateControl() {
        controlItem.button?.image = BrandArtwork.controlIcon(isCollapsed: state.isCollapsed)
        let action = state.isCollapsed ? "Afficher les icônes" : "Masquer les icônes"
        controlItem.button?.toolTip = "Repli · \(action)\nClic droit : options"
        controlItem.button?.setAccessibilityLabel("Repli : \(action.lowercased())")
    }

    @objc private func controlClicked() {
        if let event = NSApp.currentEvent,
            event.type == .rightMouseUp || event.modifierFlags.contains(.control)
        {
            showOptions()
        } else {
            toggleVisibility()
        }
    }

    @objc private func dividerClicked() {
        if let event = NSApp.currentEvent,
            event.type == .rightMouseUp || event.modifierFlags.contains(.control)
        {
            showOptions()
        } else {
            collapse()
        }
    }

    @objc private func toggleVisibility() {
        if state.isCollapsed {
            reveal()
        } else {
            collapse()
        }
    }

    private func showOptions() {
        guard let button = controlItem.button else { return }
        rebuildOptions()
        controlItem.menu = optionsMenu
        button.performClick(nil)
    }

    func menuDidClose(_ menu: NSMenu) {
        // Un menu permanent intercepterait le clic gauche de bascule.
        controlItem.menu = nil
    }

    func rebuildOptions() {
        optionsMenu.removeAllItems()
        let heading = NSMenuItem(title: "Repli", action: nil, keyEquivalent: "")
        heading.isEnabled = false
        optionsMenu.addItem(heading)
        addOption(
            state.isCollapsed ? "Afficher les icônes" : "Masquer les icônes",
            action: #selector(toggleVisibility)
        )
        addOption("Organiser les icônes…", action: #selector(showSetup))
        optionsMenu.addItem(.separator())

        let atLaunch = addOption(
            "Masquer au démarrage de Repli",
            action: #selector(toggleCollapseAtLaunch)
        )
        atLaunch.state = settings.collapseAtLaunch ? .on : .off

        let login = addOption(
            "Démarrer à l’ouverture de session",
            action: #selector(toggleLogin)
        )
        switch SMAppService.mainApp.status {
        case .enabled:
            login.state = .on
        case .requiresApproval:
            login.state = .mixed
            login.title = "Autoriser le démarrage automatique…"
        default:
            login.state = .off
        }

        optionsMenu.addItem(.separator())
        addOption("Quitter Repli", action: #selector(quit))
    }

    @discardableResult
    private func addOption(_ title: String, action: Selector) -> NSMenuItem {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: "")
        item.target = self
        optionsMenu.addItem(item)
        return item
    }

    @objc private func showSetup() {
        onShowSetup?()
    }

    @objc private func toggleCollapseAtLaunch() {
        settings.collapseAtLaunch.toggle()
    }

    @objc private func toggleLogin() {
        let service = SMAppService.mainApp
        if service.status == .requiresApproval {
            SMAppService.openSystemSettingsLoginItems()
            return
        }
        do {
            if service.status == .enabled {
                try service.unregister()
            } else {
                guard Self.isInstalledInApplications else {
                    throw RepliError.installForLogin
                }
                try service.register()
                if service.status == .requiresApproval {
                    SMAppService.openSystemSettingsLoginItems()
                }
            }
        } catch {
            onError?(error)
        }
    }

    private static var isInstalledInApplications: Bool {
        let appURL = Bundle.main.bundleURL.resolvingSymlinksInPath()
        let folders = [
            URL(fileURLWithPath: "/Applications", isDirectory: true),
            FileManager.default.homeDirectoryForCurrentUser
                .appendingPathComponent("Applications", isDirectory: true)
        ]
        return folders.contains { folder in
            appURL.path.hasPrefix(folder.resolvingSymlinksInPath().path + "/")
        }
    }

    @objc private func quit() {
        NSApp.terminate(nil)
    }

    // Vérifie de vrais NSStatusItem sans piloter les autres apps.
    var diagnosticSnapshot: (dividerLength: CGFloat, safelyPositioned: Bool, hasIcon: Bool) {
        (
            dividerItem.length,
            dividerIsSafelyPositioned,
            controlItem.button?.image != nil
        )
    }

    var controlIsOnScreen: Bool {
        guard let window = controlItem.button?.window, window.isVisible else { return false }
        return NSScreen.screens.contains { $0.frame.contains(window.frame) }
    }
}
