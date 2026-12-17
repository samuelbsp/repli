import AppKit

@MainActor
enum SmokeTest {
    struct Failure: LocalizedError {
        let message: String
        var errorDescription: String? { message }
    }

    static func run(statusBar: StatusBarController, settings: AppSettings) async throws {
        // Créé après le séparateur, ce témoin apparaît à sa gauche.
        let fixture = NSStatusBar.system.statusItem(withLength: 24)
        fixture.button?.image = NSImage(
            systemSymbolName: "star",
            accessibilityDescription: "Témoin de test temporaire"
        )
        defer {
            statusBar.reveal()
            NSStatusBar.system.removeStatusItem(fixture)
        }
        await settleLayout()
        try check(!statusBar.state.isCollapsed, "Les icônes doivent être visibles au départ.")
        try check(statusBar.diagnosticSnapshot.hasIcon, "Le bouton doit avoir une image.")
        try check(isOnScreen(fixture), "Le témoin doit être visible avant le repli.")
        try check(
            statusBar.diagnosticSnapshot.safelyPositioned,
            "Le séparateur doit être à gauche du bouton."
        )
        try check(statusBar.collapse(reportError: false), "Le repli doit réussir.")
        try check(statusBar.state.isCollapsed, "L’état doit être replié.")
        try check(
            statusBar.diagnosticSnapshot.dividerLength == MenuBarState.collapsedLength,
            "Le séparateur doit repousser les icônes."
        )
        await settleLayout()
        try check(!isOnScreen(fixture), "L’icône témoin doit être effectivement hors écran.")
        try check(statusBar.controlIsOnScreen, "Le bouton de Repli doit rester accessible.")
        statusBar.reveal()
        await settleLayout()
        try check(
            statusBar.diagnosticSnapshot.dividerLength == MenuBarState.expandedLength,
            "Le séparateur doit retrouver sa largeur initiale."
        )
        try check(!statusBar.state.isCollapsed, "Les icônes doivent être restaurées.")
        try check(isOnScreen(fixture), "L’icône témoin doit réapparaître après restauration.")
        statusBar.rebuildOptions()
        try check(
            statusBar.optionsMenu.items.contains { $0.title == "Quitter Repli" },
            "Le menu doit permettre de quitter l’app."
        )

        let setup = SetupWindowController(settings: settings)
        try check(setup.window != nil, "La fenêtre d’accueil doit être construite.")
        try check(
            (setup.window?.contentView?.bounds.height ?? 0) > 300,
            "La fenêtre doit avoir une taille utilisable."
        )
        if let index = CommandLine.arguments.firstIndex(of: "--preview"),
            CommandLine.arguments.indices.contains(index + 1)
        {
            try setup.savePreview(
                to: URL(fileURLWithPath: CommandLine.arguments[index + 1])
            )
        }
    }

    private static func check(_ condition: @autoclosure () -> Bool, _ message: String) throws {
        if !condition() { throw Failure(message: message) }
    }

    private static func isOnScreen(_ item: NSStatusItem) -> Bool {
        guard let window = item.button?.window, window.isVisible else { return false }
        return NSScreen.screens.contains { $0.frame.intersects(window.frame) }
    }

    private static func settleLayout() async {
        await withCheckedContinuation { continuation in
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                continuation.resume()
            }
        }
    }
}
