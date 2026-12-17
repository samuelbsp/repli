import Foundation

// Petit exécuteur autonome : XCTest nécessite Xcode complet sur macOS.
// Ces tests fonctionnent aussi avec les seuls Command Line Tools.
private struct TestFailure: LocalizedError {
    let message: String
    var errorDescription: String? { message }
}

private func expect(
    _ condition: @autoclosure () -> Bool,
    _ message: String
) throws {
    if !condition() { throw TestFailure(message: message) }
}

private func withSettings(_ test: (AppSettings, UserDefaults) throws -> Void) throws {
    let suite = "Repli.Tests.\(UUID().uuidString)"
    let defaults = UserDefaults(suiteName: suite)!
    defer { defaults.removePersistentDomain(forName: suite) }
    try test(AppSettings(defaults: defaults), defaults)
}

@main
struct CoreTests {
    static func main() {
        let tests: [(String, () throws -> Void)] = [
            ("Icônes visibles au départ", {
                let state = MenuBarState()
                try expect(!state.isCollapsed, "L’état initial doit être déplié.")
                try expect(state.dividerLength == 16, "Le séparateur initial doit être court.")
            }),
            ("Masquage et restauration", {
                var state = MenuBarState()
                state.collapse()
                try expect(state.isCollapsed, "L’état doit être replié.")
                try expect(state.dividerLength == 10_000, "Le séparateur doit être long.")
                state.reveal()
                try expect(!state.isCollapsed, "L’état doit être déplié.")
                try expect(state.dividerLength == 16, "Le séparateur doit être restauré.")
            }),
            ("Opérations répétées sans dérive", {
                var state = MenuBarState()
                for _ in 0..<100 { state.collapse() }
                try expect(state.isCollapsed, "Le repli doit être idempotent.")
                for _ in 0..<100 { state.reveal() }
                try expect(state.dividerLength == 16, "La restauration doit être idempotente.")
            }),
            ("Séparateur à gauche, icônes intermédiaires permises", {
                try expect(MenuBarState.canCollapse(
                    dividerMaxX: 800, controlMinX: 1_200, onSameScreen: true
                ), "Des icônes peuvent rester entre le séparateur et Repli.")
            }),
            ("Éléments adjacents et tolérance d’arrondi", {
                try expect(MenuBarState.canCollapse(
                    dividerMaxX: 800, controlMinX: 800, onSameScreen: true
                ), "Deux éléments adjacents doivent être permis.")
                try expect(MenuBarState.canCollapse(
                    dividerMaxX: 800.5, controlMinX: 800, onSameScreen: true
                ), "Une fraction de point d’arrondi doit être tolérée.")
            }),
            ("Protection contre le masquage du bouton de Repli", {
                try expect(!MenuBarState.canCollapse(
                    dividerMaxX: 1_200, controlMinX: 800, onSameScreen: true
                ), "Le séparateur ne doit pas être à droite de Repli.")
            }),
            ("Protection en cas d’écrans distincts", {
                try expect(!MenuBarState.canCollapse(
                    dividerMaxX: 100, controlMinX: 200, onSameScreen: false
                ), "Les deux éléments doivent être sur le même écran.")
            }),
            ("Rejet des positions invalides", {
                try expect(!MenuBarState.canCollapse(
                    dividerMaxX: .nan, controlMinX: 200, onSameScreen: true
                ), "NaN doit être rejeté.")
                try expect(!MenuBarState.canCollapse(
                    dividerMaxX: 100, controlMinX: .infinity, onSameScreen: true
                ), "Une position infinie doit être rejetée.")
            }),
            ("Premier lancement sans masquage prématuré", {
                try withSettings { settings, _ in
                    try expect(!settings.completedSetup, "Le guide doit être proposé.")
                    try expect(settings.collapseAtLaunch, "Le réglage par défaut doit être actif.")
                    try expect(!settings.shouldCollapseOnLaunch, "Le premier lancement reste visible.")
                }
            }),
            ("Masquage au lancement après configuration", {
                try withSettings { settings, _ in
                    settings.completedSetup = true
                    try expect(settings.shouldCollapseOnLaunch, "La configuration doit être respectée.")
                }
            }),
            ("Respect du choix de laisser les icônes visibles", {
                try withSettings { settings, _ in
                    settings.completedSetup = true
                    settings.collapseAtLaunch = false
                    try expect(!settings.shouldCollapseOnLaunch, "Le choix doit être respecté.")
                }
            }),
            ("Persistance sans écrasement des réglages", {
                try withSettings { settings, defaults in
                    settings.completedSetup = true
                    settings.collapseAtLaunch = false
                    let restored = AppSettings(defaults: defaults)
                    try expect(restored.completedSetup, "La configuration doit être conservée.")
                    try expect(!restored.collapseAtLaunch, "Le réglage ne doit pas être écrasé.")
                }
            })
        ]

        var failures = 0
        for (name, test) in tests {
            do {
                try test()
                print("✓ \(name)")
            } catch {
                failures += 1
                fputs("✗ \(name) : \(error.localizedDescription)\n", stderr)
            }
        }
        print("\(tests.count - failures)/\(tests.count) tests réussis.")
        if failures > 0 { exit(1) }
    }
}
