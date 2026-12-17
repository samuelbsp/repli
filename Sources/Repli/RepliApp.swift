import AppKit

@main
struct RepliApp {
    @MainActor
    static func main() {
        let application = NSApplication.shared
        let delegate = AppDelegate(
            isSmokeTest: CommandLine.arguments.contains("--smoke-test")
        )
        application.delegate = delegate
        withExtendedLifetime(delegate) {
            application.run()
        }
    }
}
