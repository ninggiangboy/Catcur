import AppKit

final class AppDelegate: NSObject, NSApplicationDelegate {
    private let bench = Bench.fromEnvironment()
    private var controller: CatController?

    func applicationDidFinishLaunching(_ notification: Notification) {
        let settings = bench?.settings() ?? Settings()
        let controller = CatController(settings: settings, bench: bench)
        self.controller = controller
        controller.start()
        bench?.start()
    }

    func applicationWillTerminate(_ notification: Notification) {
        controller?.stop()
    }
}
