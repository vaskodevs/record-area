// What to mark on which display, and the arithmetic. Everything here is in real pixels, from the top left, like OBS.
import AppKit

struct Pixels: Codable, Hashable {
    var w: Int, h: Int
    var text: String { "\(w) × \(h)" }
}

enum SizeChoice: Codable, Hashable {
    case fixed(Pixels)
    case biggestWide      // the biggest 16:9 that fits
    case biggestVertical  // the biggest 9:16 that fits
    case custom
}

enum Place: String, Codable, CaseIterable {
    case topLeft = "Top left", top = "Top", topRight = "Top right"
    case left = "Left", center = "Center", right = "Right"
    case bottomLeft = "Bottom left", bottom = "Bottom", bottomRight = "Bottom right"
    var column: Int { Place.allCases.firstIndex(of: self)! % 3 }
    var row: Int { Place.allCases.firstIndex(of: self)! / 3 }
}

struct Setting: Codable, Equatable {
    var on = false
    var size: SizeChoice
    var place = Place.center
    var custom: Pixels
}

enum Sizes {
    static let wide = [Pixels(w: 1280, h: 720), Pixels(w: 1920, h: 1080), Pixels(w: 2560, h: 1440), Pixels(w: 3840, h: 2160)]
    static let vertical = [Pixels(w: 720, h: 1280), Pixels(w: 1080, h: 1920)]
    static let square = [Pixels(w: 1080, h: 1080), Pixels(w: 1440, h: 1440)]

    static func fits(_ p: Pixels, _ screen: Pixels) -> Bool { p.w <= screen.w && p.h <= screen.h }

    /// The biggest rw:rh shape inside the screen, with even sides (video encoders want even numbers).
    static func biggest(_ rw: Int, _ rh: Int, in s: Pixels) -> Pixels {
        s.w * rh >= s.h * rw ? Pixels(w: s.h * rw / rh / 2 * 2, h: s.h / 2 * 2) : Pixels(w: s.w / 2 * 2, h: s.w * rh / rw / 2 * 2)
    }

    /// The first choice for a new display: the biggest usual 16:9 size that leaves room for a line.
    static func start(for s: Pixels) -> SizeChoice {
        wide.last { fits($0, s) && $0 != s }.map { .fixed($0) } ?? .biggestWide
    }

    /// The choice really used: a size that no longer fits (another resolution) falls back, the saved one stays saved.
    static func usable(_ c: SizeChoice, on s: Pixels) -> SizeChoice {
        if case .fixed(let p) = c, !fits(p, s) { return start(for: s) }
        return c
    }

    static func pixels(_ set: Setting, on s: Pixels) -> Pixels {
        switch usable(set.size, on: s) {
        case .fixed(let p): return p
        case .biggestWide: return biggest(16, 9, in: s)
        case .biggestVertical: return biggest(9, 16, in: s)
        case .custom: return Pixels(w: min(max(set.custom.w, 100), s.w) / 2 * 2, h: min(max(set.custom.h, 100), s.h) / 2 * 2)
        }
    }

    /// The recorded part. The corner sits on whole points (`scale` pixels), so the lines are never a half pixel off.
    static func area(_ set: Setting, on s: Pixels, scale: Int) -> CGRect {
        let p = pixels(set, on: s)
        func start(_ free: Int, _ step: Int) -> Int { [0, free / 2, free][step] / scale * scale }
        return CGRect(x: start(s.w - p.w, set.place.column), y: start(s.h - p.h, set.place.row), width: p.w, height: p.h)
    }

    /// The four lines, just outside `area` and inside `screen` (both in points, same axes). A side on the screen's edge has none.
    static func lines(around a: CGRect, in screen: CGRect, line t: CGFloat) -> [CGRect] {
        [CGRect(x: a.minX - t, y: a.minY - t, width: t, height: a.height + 2 * t),
         CGRect(x: a.maxX, y: a.minY - t, width: t, height: a.height + 2 * t),
         CGRect(x: a.minX, y: a.minY - t, width: a.width, height: t),
         CGRect(x: a.minX, y: a.maxY, width: a.width, height: t)]
            .map { $0.intersection(screen) }.filter { !$0.isNull && $0.width > 0 && $0.height > 0 }
    }
}

struct Display: Identifiable, Equatable {
    let id: String      // stays the same when the display is unplugged and comes back
    var name: String
    let frame: CGRect   // points, AppKit axes
    let scale: Int
    var pixels: Pixels { Pixels(w: Int(frame.width) * scale, h: Int(frame.height) * scale) }

    static func all() -> [Display] {
        var seen: [String: Int] = [:]
        return NSScreen.screens.map { s in
            let number = s.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as? CGDirectDisplayID ?? 0
            let uuid = CGDisplayCreateUUIDFromDisplayID(number)?.takeRetainedValue()
            let id = uuid.map { CFUUIDCreateString(nil, $0) as String } ?? "\(number)"
            seen[s.localizedName, default: 0] += 1
            let n = seen[s.localizedName]!
            return Display(id: id, name: n > 1 ? "\(s.localizedName) (\(n))" : s.localizedName, frame: s.frame, scale: max(1, Int(s.backingScaleFactor)))
        }
    }
}

final class Store: ObservableObject {
    @Published private(set) var displays: [Display] = []
    @Published private var settings: [String: Setting] = [:]
    @Published var shown = true { didSet { changed() } }   // the main switch; every start begins with it on
    var changed: () -> Void = {}
    private let key = "settings"

    init() {
        if let d = UserDefaults.standard.data(forKey: key), let s = try? JSONDecoder().decode([String: Setting].self, from: d) { settings = s }
        let firstStart = settings.isEmpty
        refresh()
        if firstStart, let widest = displays.max(by: { $0.pixels.w < $1.pixels.w }) { settings[widest.id]?.on = true }
    }

    func refresh() {
        displays = Display.all()
        for d in displays where settings[d.id] == nil {
            settings[d.id] = Setting(size: Sizes.start(for: d.pixels), custom: Sizes.biggest(4, 3, in: Pixels(w: d.pixels.w / 2, h: d.pixels.h / 2)))
        }
        changed()
    }

    subscript(_ d: Display) -> Setting {
        get { settings[d.id] ?? Setting(size: .biggestWide, custom: Pixels(w: 1280, h: 960)) }
        set {
            settings[d.id] = newValue
            if let data = try? JSONEncoder().encode(settings) { UserDefaults.standard.set(data, forKey: key) }
            changed()
        }
    }

    func area(_ d: Display) -> CGRect { Sizes.area(self[d], on: d.pixels, scale: d.scale) }

    /// The lines on the screen, in points, for a display.
    func lines(_ d: Display, thickness: CGFloat = 4) -> [CGRect] {
        guard shown, self[d].on else { return [] }
        let a = area(d), k = CGFloat(d.scale)
        let points = CGRect(x: d.frame.minX + a.minX / k, y: d.frame.maxY - a.maxY / k, width: a.width / k, height: a.height / k)
        return Sizes.lines(around: points, in: d.frame, line: thickness)
    }
}
