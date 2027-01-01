import AppKit
import CatcurCore
import IOSurface

/// A view that shows reused pixel buffers, drawn on the CPU.
///
/// The window server keeps reading a surface for a few frames after it is replaced, so two buffers
/// are not enough: drawing into one it still holds shows a blank or half-drawn frame. Only free
/// surfaces are drawn into, and the pool grows until there is always one.
final class SurfaceView: NSView {
    private struct Buffer {
        let surface: IOSurface
        let context: CGContext
    }

    private var buffers: [Buffer] = []
    private var index = 0
    private static let mostBuffers = 6
    private var pixelScale: CGFloat = 0
    private var pointSize = NSSize.zero

    override init(frame: NSRect) {
        super.init(frame: frame)
        layer = CALayer()
        wantsLayer = true
    }

    required init?(coder: NSCoder) { fatalError("not used") }

    private func makeBuffer(width: Int, height: Int) -> Buffer? {
        guard let surface = IOSurface(properties: [
            .width: width, .height: height, .bytesPerElement: 4, .pixelFormat: 0x4247_5241 as UInt32, // BGRA
        ]) else { return nil }
        if let space = CGCanvas.colorSpace.copyPropertyList() {
            IOSurfaceSetValue(surface, kIOSurfaceColorSpace, space)
        }
        let info = CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue
        guard let context = CGContext(data: surface.baseAddress, width: width, height: height, bitsPerComponent: 8,
                                      bytesPerRow: surface.bytesPerRow, space: CGCanvas.colorSpace, bitmapInfo: info) else { return nil }
        return Buffer(surface: surface, context: context)
    }

    /// Draws a new frame in y-down points. Returns false if there was no buffer to draw into,
    /// in which case the previous frame stays on screen.
    @discardableResult
    func render(scale: CGFloat, _ body: (CGContext) -> Void) -> Bool {
        let size = bounds.size
        let width = Int(size.width * scale), height = Int(size.height * scale)
        guard width > 0, height > 0 else { return false }
        if scale != pixelScale || size != pointSize {
            buffers = []
            index = 0
            pixelScale = scale
            pointSize = size
            layer?.contentsScale = scale
        }
        var free = buffers.indices.first { $0 != index && !buffers[$0].surface.isInUse }
        if free == nil && buffers.count < Self.mostBuffers, let extra = makeBuffer(width: width, height: height) {
            buffers.append(extra)
            free = buffers.count - 1
        }
        guard let next = free else { return false }
        index = next
        let buffer = buffers[index]
        buffer.surface.lock(options: [], seed: nil)
        let context = buffer.context
        context.saveGState()
        context.clear(CGRect(x: 0, y: 0, width: context.width, height: context.height))
        context.translateBy(x: 0, y: CGFloat(context.height))
        context.scaleBy(x: scale, y: -scale)
        body(context)
        context.restoreGState()
        buffer.surface.unlock(options: [], seed: nil)
        layer?.contents = buffer.surface
        return true
    }
}
