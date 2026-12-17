import Foundation

struct MenuBarState {
    static let expandedLength: Double = 16
    static let collapsedLength: Double = 10_000

    private(set) var isCollapsed = false

    var dividerLength: Double {
        isCollapsed ? Self.collapsedLength : Self.expandedLength
    }

    mutating func collapse() {
        isCollapsed = true
    }

    mutating func reveal() {
        isCollapsed = false
    }

    /// Refuse de replier si cela risque de cacher notre propre bouton.
    static func canCollapse(
        dividerMaxX: Double,
        controlMinX: Double,
        onSameScreen: Bool
    ) -> Bool {
        onSameScreen
            && dividerMaxX.isFinite
            && controlMinX.isFinite
            && dividerMaxX <= controlMinX + 1
    }
}
