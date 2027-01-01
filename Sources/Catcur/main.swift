import AppKit

let arguments = CommandLine.arguments
if arguments.count == 3 && ["--render-icon", "--render-sheet", "--render-cats"].contains(arguments[1]) {
    let url = URL(fileURLWithPath: arguments[2])
    do {
        if arguments[1] == "--render-icon" {
            try OfflineRender.iconSet(into: url)
        } else if arguments[1] == "--render-sheet" {
            try OfflineRender.poseSheet(to: url)
        } else {
            try OfflineRender.catSheet(to: url)
        }
    } catch {
        FileHandle.standardError.write(Data("render failed: \(error.localizedDescription)\n".utf8))
        exit(1)
    }
} else {
    let app = NSApplication.shared
    let delegate = AppDelegate()
    app.delegate = delegate
    app.setActivationPolicy(.accessory)
    app.run()
}
