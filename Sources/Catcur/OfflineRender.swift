import AppKit
import CatcurCore
import ImageIO
import UniformTypeIdentifiers

/// Draws PNG files without opening a window: the app icon, and a sheet of poses to compare
/// with docs/design/preview.html.
enum OfflineRender {
    private static func png(width: Int, height: Int, to url: URL, _ body: (CGContext) -> Void) throws {
        let info = CGImageAlphaInfo.premultipliedLast.rawValue
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0,
                                      space: CGCanvas.colorSpace, bitmapInfo: info) else { throw CocoaError(.fileWriteUnknown) }
        context.translateBy(x: 0, y: CGFloat(height))
        context.scaleBy(x: 1, y: -1)
        body(context)
        guard let image = context.makeImage(),
              let file = CGImageDestinationCreateWithURL(url as CFURL, UTType.png.identifier as CFString, 1, nil) else {
            throw CocoaError(.fileWriteUnknown)
        }
        CGImageDestinationAddImage(file, image, nil)
        if !CGImageDestinationFinalize(file) { throw CocoaError(.fileWriteUnknown) }
    }

    /// The sitting cat facing forward, cropped at the chest, on the accent purple.
    static func iconSet(into folder: URL) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let drawer = CatDrawer()
        for points in [16, 32, 128, 256, 512] {
            for factor in [1, 2] {
                let side = points * factor
                let name = factor == 1 ? "icon_\(points)x\(points).png" : "icon_\(points)x\(points)@2x.png"
                try png(width: side, height: side, to: folder.appendingPathComponent(name)) { context in
                    let s = Double(side)
                    context.addPath(CGPath(roundedRect: CGRect(x: 0, y: 0, width: s, height: s),
                                           cornerWidth: s * 0.225, cornerHeight: s * 0.225, transform: nil))
                    context.clip()
                    context.setFillColor(CGColor(srgbRed: 160 / 255, green: 140 / 255, blue: 1, alpha: 1))
                    context.fill(CGRect(x: 0, y: 0, width: s, height: s))
                    drawer.draw(CGCanvas(context), PoseLibrary.pose(.sit, 0.5), DrawOptions(
                        x: s / 2, y: s * 1.17, scale: s / 89.3, yaw: .pi / 2, time: 0.5, shadow: false))
                }
            }
        }
    }

    /// One row per cat and coat: sitting from the front and side, running, seen from behind,
    /// loafing and asleep.
    static func catSheet(to url: URL) throws {
        let drawer = CatDrawer()
        let views: [(PoseName, Double)] = [(.sit, .pi / 2), (.sit, 0.9), (.run, 0.15), (.walk, -0.9), (.loaf, 2.2), (.sleep, 0.6)]
        let looks = CatKind.allCases.flatMap { kind in kind.coats.map { CatLook(kind, coat: $0.id) } }
        let cell = 170, factor = 2
        try png(width: views.count * cell * factor, height: looks.count * cell * factor, to: url) { context in
            context.setFillColor(CGColor(gray: 0.86, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: views.count * cell * factor, height: looks.count * cell * factor))
            context.scaleBy(x: CGFloat(factor), y: CGFloat(factor))
            for (row, look) in looks.enumerated() {
                for (column, view) in views.enumerated() {
                    drawer.draw(CGCanvas(context), PoseLibrary.pose(view.0, 0.5), DrawOptions(
                        x: Double(column * cell + 85), y: Double(row * cell + 140), scale: 1, yaw: view.1, time: 0.5, look: look))
                }
            }
        }
    }

    /// Eight walking directions, then every pose, each in a 160 pt cell.
    static func poseSheet(to url: URL) throws {
        let drawer = CatDrawer()
        var cells: [(PoseName, Double)] = (0..<8).map { (.walk, Double($0) * .pi / 4 + 0.001) }
        cells += PoseName.allCases.map { ($0, 0.7) }
        let columns = 8, cell = 160, factor = 2
        let rows = (cells.count + columns - 1) / columns
        try png(width: columns * cell * factor, height: rows * cell * factor, to: url) { context in
            context.setFillColor(CGColor(gray: 1, alpha: 1))
            context.fill(CGRect(x: 0, y: 0, width: columns * cell * factor, height: rows * cell * factor))
            context.scaleBy(x: CGFloat(factor), y: CGFloat(factor))
            for (i, (name, yaw)) in cells.enumerated() {
                let x = Double(i % columns * cell), y = Double(i / columns * cell)
                drawer.draw(CGCanvas(context), PoseLibrary.pose(name, 0.5), DrawOptions(x: x + 80, y: y + 128, yaw: yaw, time: 0.5))
            }
        }
    }
}
