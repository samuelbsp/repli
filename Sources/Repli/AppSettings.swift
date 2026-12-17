import Foundation

final class AppSettings {
    private enum Key {
        static let completedSetup = "completedSetup"
        static let collapseAtLaunch = "collapseAtLaunch"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Key.completedSetup: false,
            Key.collapseAtLaunch: true
        ])
    }

    var completedSetup: Bool {
        get { defaults.bool(forKey: Key.completedSetup) }
        set { defaults.set(newValue, forKey: Key.completedSetup) }
    }

    var collapseAtLaunch: Bool {
        get { defaults.bool(forKey: Key.collapseAtLaunch) }
        set { defaults.set(newValue, forKey: Key.collapseAtLaunch) }
    }

    var shouldCollapseOnLaunch: Bool {
        completedSetup && collapseAtLaunch
    }
}
