import AppKit
import CatcurCore
import QuartzCore

/// Measurement mode for `scripts/measure.sh`. A scripted pointer replaces the real one, real input
/// is ignored, settings are not saved, and the app prints its own CPU, memory and frame times.
final class Bench {
    enum Mode: String { case sleeping, sitting, running }

    private static let suite = "app.catcur.Catcur.bench"
    private let mode: Mode
    private let warmUp: Double
    private let duration: Double
    private let origin: SIMD2<Double>
    private let begun = CACurrentMediaTime()
    private var frameTimes: [Double] = []
    private var measuring = false

    static func fromEnvironment() -> Bench? {
        let environment = ProcessInfo.processInfo.environment
        guard let mode = environment["CATCUR_BENCH"].flatMap(Mode.init) else { return nil }
        return Bench(mode: mode,
                     warmUp: environment["CATCUR_BENCH_WARMUP"].flatMap(Double.init) ?? 8,
                     duration: environment["CATCUR_BENCH_SECONDS"].flatMap(Double.init) ?? 60)
    }

    private init(mode: Mode, warmUp: Double, duration: Double) {
        self.mode = mode
        self.warmUp = warmUp
        self.duration = duration
        let frame = Screens.frames().first ?? .zero
        origin = SIMD2(frame.midX, frame.midY)
    }

    func settings() -> Settings {
        let store = UserDefaults(suiteName: Self.suite)!
        store.removePersistentDomain(forName: Self.suite)
        let settings = Settings(store: store)
        var preferences = settings.preferences
        preferences.putToSleep = mode == .sleeping
        settings.preferences = preferences
        return settings
    }

    func pointer(at time: Double) -> SIMD2<Double> {
        let t = time - begun
        switch mode {
        case .sleeping: return origin
        case .sitting:
            // A one point nudge now and then keeps the cat from loafing.
            return origin + SIMD2(Int(t / 10) % 2 == 0 ? 0 : 1, 0)
        case .running:
            return origin + SIMD2(cos(t * 2) * 320, sin(t * 2) * 220)
        }
    }

    func record(frameTime: Double) {
        if measuring { frameTimes.append(frameTime) }
    }

    func start() {
        after(warmUp) { [self] in
            measuring = true
            let cpu = Self.cpuSeconds(), wall = CACurrentMediaTime()
            after(duration) { [self] in
                let used = (Self.cpuSeconds() - cpu) / (CACurrentMediaTime() - wall) * 100
                let sorted = frameTimes.sorted()
                let p95 = sorted.isEmpty ? 0 : sorted[min(sorted.count - 1, Int(Double(sorted.count) * 0.95))] * 1000
                print(String(format: "%@: cpu %.2f%% of one core, footprint %.1f MB, %d frames (%.1f fps), draw p95 %.2f ms",
                             mode.rawValue, used, Self.footprintMB(), sorted.count, Double(sorted.count) / duration, p95))
                fflush(stdout)
                UserDefaults(suiteName: Self.suite)?.removePersistentDomain(forName: Self.suite)
                NSApp.terminate(nil)
            }
        }
    }

    private func after(_ seconds: Double, _ body: @escaping () -> Void) {
        let timer = Timer(timeInterval: seconds, repeats: false) { _ in body() }
        RunLoop.main.add(timer, forMode: .common)
    }

    private static func cpuSeconds() -> Double {
        var usage = rusage()
        getrusage(RUSAGE_SELF, &usage)
        func seconds(_ t: timeval) -> Double { Double(t.tv_sec) + Double(t.tv_usec) / 1e6 }
        return seconds(usage.ru_utime) + seconds(usage.ru_stime)
    }

    /// The figure Activity Monitor shows as Memory.
    private static func footprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? Double(info.phys_footprint) / 1_048_576 : 0
    }
}
