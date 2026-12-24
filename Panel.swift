// The panel under the menu bar icon: one card per display.
import SwiftUI

let lime = Color(.sRGB, red: 0xB6 / 255, green: 0xF2 / 255, blue: 0x3C / 255)

struct Panel: View {
    @ObservedObject var store: Store
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Record Area").font(.headline)
                Spacer()
                Text(store.shown ? "Lines on" : "Lines off").font(.callout).foregroundStyle(.secondary)
                Toggle("Lines", isOn: $store.shown).labelsHidden().toggleStyle(.switch).tint(lime)
            }
            if store.displays.count > 3 {
                ScrollView { cards }.frame(height: 620)
            } else {
                cards
            }
            HStack {
                Text("Sizes are in real pixels, as OBS records them.").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.controlSize(.small)
            }
        }
        .padding(14)
        .frame(width: 410)
    }
    var cards: some View {
        VStack(spacing: 10) { ForEach(store.displays) { Card(store: store, display: $0) } }
    }
}

struct Card: View {
    @ObservedObject var store: Store
    let display: Display
    private var setting: Binding<Setting> { Binding(get: { store[display] }, set: { store[display] = $0 }) }

    var body: some View {
        let s = store[display], px = display.pixels, a = store.area(display)
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                Preview(screen: px, area: a, on: s.on && store.shown).frame(width: 96, height: 60)
                VStack(alignment: .leading, spacing: 2) {
                    Text(display.name).font(.body.weight(.semibold)).lineLimit(1).minimumScaleFactor(0.85)
                    Text("\(px.text) pixels").font(.caption).foregroundStyle(.secondary)
                }
                Spacer()
                Toggle(display.name, isOn: setting.on).labelsHidden().toggleStyle(.switch).tint(lime)
            }
            if s.on {
                Grid(alignment: .leading, horizontalSpacing: 10, verticalSpacing: 8) {
                    GridRow {
                        Text("Size").foregroundStyle(.secondary)
                        Picker("Size", selection: Binding(get: { Sizes.usable(s.size, on: px) }, set: { store[display].size = $0 })) { sizes(px) }
                            .labelsHidden()
                    }
                    if s.size == .custom {
                        GridRow {
                            Text("")
                            HStack(spacing: 6) {
                                NumberField(value: setting.custom.w, limit: px.w)
                                Text("×").foregroundStyle(.secondary)
                                NumberField(value: setting.custom.h, limit: px.h)
                                Text("pixels").foregroundStyle(.secondary)
                            }
                        }
                    }
                    GridRow {
                        Text("Position").foregroundStyle(.secondary)
                        Picker("Position", selection: setting.place) {
                            ForEach(Place.allCases, id: \.self) { p in
                                Text(p.rawValue).tag(p)
                                if p.column == 2 && p.row < 2 { Divider() }
                            }
                        }.labelsHidden()
                    }
                    GridRow {
                        Text("In OBS").foregroundStyle(.secondary)
                        Text("Position \(minus(a.minX)), \(minus(a.minY))   Size \(px.text)").monospacedDigit().textSelection(.enabled)
                    }
                }
                .font(.callout)
                if Int(a.width) >= px.w && Int(a.height) >= px.h {
                    Text("This size fills the whole display, so there is no line to draw.").font(.caption).foregroundStyle(.orange)
                }
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10).fill(.white.opacity(0.06)))
    }

    private func minus(_ v: CGFloat) -> String { v == 0 ? "0" : "-\(Int(v))" }

    @ViewBuilder private func sizes(_ px: Pixels) -> some View {
        Section("Wide, 16:9") {
            list(Sizes.wide, px)
            Text("Biggest that fits: \(Sizes.biggest(16, 9, in: px).text)").tag(SizeChoice.biggestWide)
        }
        Section("Vertical, 9:16") {
            list(Sizes.vertical, px)
            Text("Biggest vertical that fits: \(Sizes.biggest(9, 16, in: px).text)").tag(SizeChoice.biggestVertical)
        }
        Section("Square") { list(Sizes.square, px) }
        Section("Your own") { Text("Custom…").tag(SizeChoice.custom) }
    }
    private func list(_ all: [Pixels], _ px: Pixels) -> some View {
        ForEach(all.filter { Sizes.fits($0, px) }, id: \.self) { Text($0.text).tag(SizeChoice.fixed($0)) }
    }
}

/// A whole number from 100 to `limit`; used when you press Enter or leave the field.
struct NumberField: View {
    @Binding var value: Int
    let limit: Int
    // An object, not @State: @State needs a compiler plugin that only comes with the full Xcode.
    private final class Typed: ObservableObject { @Published var text = "" }
    @StateObject private var typed = Typed()
    @FocusState private var focused: Bool
    var body: some View {
        TextField("", text: $typed.text).frame(width: 64).multilineTextAlignment(.trailing).textFieldStyle(.roundedBorder).focused($focused)
            .onAppear { typed.text = "\(value)" }
            .onChange(of: value) { _, v in typed.text = "\(v)" }
            .onSubmit(use)
            .onChange(of: focused) { _, f in if !f { use() } }
    }
    private func use() {
        if let n = Int(typed.text.filter(\.isNumber)) { value = min(max(n, 100), limit) / 2 * 2 }
        typed.text = "\(value)"
    }
}

/// The display, small, with the recorded part in it.
struct Preview: View {
    let screen: Pixels, area: CGRect, on: Bool
    var body: some View {
        Canvas { c, size in
            let k = min((size.width - 2) / CGFloat(screen.w), (size.height - 2) / CGFloat(screen.h))
            let s = CGRect(x: (size.width - CGFloat(screen.w) * k) / 2, y: (size.height - CGFloat(screen.h) * k) / 2, width: CGFloat(screen.w) * k, height: CGFloat(screen.h) * k)
            let a = CGRect(x: s.minX + area.minX * k, y: s.minY + area.minY * k, width: area.width * k, height: area.height * k)
            c.fill(Path(roundedRect: s, cornerRadius: 3), with: .color(.black.opacity(0.55)))
            c.stroke(Path(roundedRect: s, cornerRadius: 3), with: .color(.white.opacity(0.35)))
            if on {
                c.fill(Path(a), with: .color(lime.opacity(0.18)))
                c.stroke(Path(a), with: .color(lime), lineWidth: 1.5)
            }
        }
    }
}
