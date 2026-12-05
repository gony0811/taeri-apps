import SwiftUI
import UIKit
import AudioToolbox

// MARK: - 브러시·점·선·레이어

enum DrawBrush: String, Codable, CaseIterable, Identifiable {
    case pencil, brush, marker, crayon, eraser, fill

    var id: String { rawValue }

    var title: String {
        switch self {
        case .pencil: return "연필"
        case .brush: return "브러시"
        case .marker: return "마커"
        case .crayon: return "크레용"
        case .eraser: return "지우개"
        case .fill: return "채우기"
        }
    }

    var symbol: String {
        switch self {
        case .pencil: return "pencil"
        case .brush: return "paintbrush.pointed.fill"
        case .marker: return "highlighter"
        case .crayon: return "pencil.tip"
        case .eraser: return "eraser.fill"
        case .fill: return "drop.fill"
        }
    }

    /// 기본 불투명도
    var baseOpacity: CGFloat {
        switch self {
        case .pencil: return 0.85
        case .brush: return 0.55
        case .marker: return 0.45
        case .crayon: return 0.9
        case .eraser: return 1
        case .fill: return 1
        }
    }
}

struct DrawPoint: Codable, Equatable {
    var x: CGFloat
    var y: CGFloat
    /// 필압 0...1 (없으면 1)
    var p: CGFloat

    var cg: CGPoint { CGPoint(x: x, y: y) }

    init(_ point: CGPoint, pressure: CGFloat = 1) {
        x = point.x
        y = point.y
        p = max(0.05, min(1, pressure))
    }
}

struct DrawStroke: Codable, Equatable, Identifiable {
    var id: UUID
    var brush: DrawBrush
    var color: String
    var width: CGFloat
    var opacity: CGFloat
    var points: [DrawPoint]

    init(brush: DrawBrush, color: String, width: CGFloat, opacity: CGFloat, points: [DrawPoint] = []) {
        self.id = UUID()
        self.brush = brush
        self.color = color
        self.width = width
        self.opacity = opacity
        self.points = points
    }
}

struct DrawLayer: Codable, Equatable, Identifiable {
    var id: UUID
    var name: String
    var visible: Bool
    var strokes: [DrawStroke]
    /// 채우기 도구로 만든 래스터(PNG)
    var rasterPNG: Data?

    init(name: String, visible: Bool = true, strokes: [DrawStroke] = [], rasterPNG: Data? = nil) {
        self.id = UUID()
        self.name = name
        self.visible = visible
        self.strokes = strokes
        self.rasterPNG = rasterPNG
    }
}

struct DrawingDoc: Codable, Equatable {
    var canvasW: CGFloat
    var canvasH: CGFloat
    var background: String
    var layers: [DrawLayer]
    var activeLayerID: UUID

    static func blank(width: CGFloat = 1024, height: CGFloat = 768) -> DrawingDoc {
        let layer = DrawLayer(name: "레이어 1")
        return DrawingDoc(
            canvasW: width,
            canvasH: height,
            background: "#ffffff",
            layers: [layer],
            activeLayerID: layer.id
        )
    }
}

// MARK: - 실행 취소 / 다시 실행

private enum DrawCommand {
    case stroke(UUID, DrawStroke)
    case unstroke(UUID, DrawStroke, Int)
    /// bakedStrokes: 채우기처럼 선을 래스터에 구웠을 때, 실행 취소로 되돌릴 선들
    case raster(UUID, old: Data?, new: Data?, bakedStrokes: [DrawStroke]?)
    case addLayer(DrawLayer, Int)
    case removeLayer(DrawLayer, Int)
    case moveLayer(Int, Int)
    case visibility(UUID, Bool)
    case background(old: String, new: String)
    case clearAll(DrawingDoc)
}

// MARK: - 저장소

final class DrawingStore: ObservableObject {
    static let pencils: [Pencil] = GameStore.pencils
    static let sizes: [CGFloat] = [4, 10, 18, 32, 48]
    static let paperColors: [(name: String, hex: String)] = [
        ("하양", "#ffffff"), ("크림", "#fff8e7"), ("연분홍", "#ffe4ec"),
        ("연하늘", "#e3f4ff"), ("연두", "#eaf7e0"), ("회색", "#ececec"),
        ("검정", "#2b2b2b"),
    ]

    @Published var doc: DrawingDoc
    @Published var brush: DrawBrush = .pencil
    @Published var color: String = "#e53935"
    @Published var size: CGFloat = 18
    @Published var opacity: CGFloat = 0.85
    @Published var liveStroke: DrawStroke? = nil
    @Published var showLayers = false
    @Published var showColorPicker = false
    @Published var showPaperColors = false
    @Published var confirmClear = false
    @Published var shareImage: UIImage? = nil
    @Published var zoom: CGFloat = 1
    @Published var offset: CGSize = .zero

    private var undoStack: [DrawCommand] = []
    private var redoStack: [DrawCommand] = []
    private let saveKey = "taeri-drawing-doc"
    private var saveWork: DispatchWorkItem?

    var canUndo: Bool { !undoStack.isEmpty }
    var canRedo: Bool { !redoStack.isEmpty }

    var activeLayerIndex: Int {
        doc.layers.firstIndex { $0.id == doc.activeLayerID } ?? 0
    }

    var activeLayer: DrawLayer {
        get { doc.layers[activeLayerIndex] }
        set { doc.layers[activeLayerIndex] = newValue }
    }

    init() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let loaded = try? JSONDecoder().decode(DrawingDoc.self, from: data),
           !loaded.layers.isEmpty {
            doc = loaded
        } else {
            doc = .blank()
        }
        opacity = brush.baseOpacity
    }

    // MARK: 도구

    func pickBrush(_ b: DrawBrush) {
        brush = b
        if b != .eraser && b != .fill {
            opacity = b.baseOpacity
        }
        click()
    }

    func pickColor(_ hex: String) {
        color = hex
        if brush == .eraser { brush = .pencil }
        showColorPicker = false
        click()
    }

    func setPaper(_ hex: String) {
        let prev = doc.background
        guard prev != hex else { return }
        doc.background = hex
        push(.background(old: prev, new: hex))
        showPaperColors = false
        scheduleSave()
        click()
    }

    // MARK: 그리기

    func beginStroke(at point: CGPoint, pressure: CGFloat) {
        guard brush != .fill else { return }
        guard activeLayer.visible else { return }
        if brush == .eraser {
            erase(at: point)
            return
        }
        let stroke = DrawStroke(
            brush: brush,
            color: color,
            width: size,
            opacity: opacity,
            points: [DrawPoint(point, pressure: pressure)]
        )
        liveStroke = stroke
    }

    func continueStroke(at point: CGPoint, pressure: CGFloat) {
        if brush == .eraser {
            erase(at: point)
            return
        }
        guard var s = liveStroke else { return }
        if let last = s.points.last {
            let dx = point.x - last.x, dy = point.y - last.y
            if (dx * dx + dy * dy) < 1.0 { return }
        }
        s.points.append(DrawPoint(point, pressure: pressure))
        liveStroke = s
    }

    func endStroke() {
        if brush == .eraser {
            scheduleSave()
            return
        }
        guard let s = liveStroke else { return }
        liveStroke = nil
        guard !s.points.isEmpty else { return }
        var layer = activeLayer
        layer.strokes.append(s)
        doc.layers[activeLayerIndex] = layer
        push(.stroke(layer.id, s))
        scheduleSave()
    }

    /// 지우개: 근처 선을 지우고, 채우기 그림이 있으면 구멍도 내요
    private func erase(at point: CGPoint) {
        var layer = activeLayer
        let reach = size / 2 + 10
        let strokes = layer.strokes
        for idx in strokes.indices.reversed() {
            let s = strokes[idx]
            if s.points.contains(where: {
                let dx = $0.x - point.x, dy = $0.y - point.y
                return (dx * dx + dy * dy).squareRoot() <= reach + s.width / 2
            }) {
                let removed = layer.strokes.remove(at: idx)
                doc.layers[activeLayerIndex] = layer
                push(.unstroke(layer.id, removed, idx))
                return
            }
        }
        if layer.rasterPNG != nil,
           let punched = DrawingRenderer.punchHole(in: layer.rasterPNG, at: point, radius: reach,
                                                   canvas: CGSize(width: doc.canvasW, height: doc.canvasH)) {
            let prev = layer.rasterPNG
            layer.rasterPNG = punched
            doc.layers[activeLayerIndex] = layer
            push(.raster(layer.id, old: prev, new: punched, bakedStrokes: nil))
        }
    }

    func cancelStroke() {
        liveStroke = nil
    }

    /// 채우기: 현재 보이는 화면을 래스터로 만든 뒤 활성 레이어에 저장
    func fill(at point: CGPoint) {
        guard brush == .fill, activeLayer.visible else { return }
        guard let filled = DrawingRenderer.floodFill(
            doc: doc,
            layerIndex: activeLayerIndex,
            at: point,
            colorHex: color,
            opacity: opacity
        ) else { return }
        let prevRaster = activeLayer.rasterPNG
        let prevStrokes = activeLayer.strokes
        var layer = activeLayer
        // 선은 래스터에 이미 들어갔으니 비워서 두 번 그려지지 않게 해요
        layer.rasterPNG = filled
        layer.strokes = []
        doc.layers[activeLayerIndex] = layer
        push(.raster(layer.id, old: prevRaster, new: filled, bakedStrokes: prevStrokes))
        scheduleSave()
        click()
    }

    // MARK: 레이어

    func addLayer() {
        let n = doc.layers.count + 1
        let layer = DrawLayer(name: "레이어 \(n)")
        doc.layers.append(layer)
        doc.activeLayerID = layer.id
        push(.addLayer(layer, doc.layers.count - 1))
        scheduleSave()
        click()
    }

    func deleteActiveLayer() {
        guard doc.layers.count > 1 else { return }
        let idx = activeLayerIndex
        let removed = doc.layers.remove(at: idx)
        doc.activeLayerID = doc.layers[min(idx, doc.layers.count - 1)].id
        push(.removeLayer(removed, idx))
        scheduleSave()
    }

    func toggleVisibility(_ id: UUID) {
        guard let i = doc.layers.firstIndex(where: { $0.id == id }) else { return }
        let prev = doc.layers[i].visible
        doc.layers[i].visible.toggle()
        push(.visibility(id, prev))
        scheduleSave()
    }

    func selectLayer(_ id: UUID) {
        doc.activeLayerID = id
        click()
    }

    func moveLayer(from: Int, to: Int) {
        guard from != to,
              doc.layers.indices.contains(from),
              doc.layers.indices.contains(to) else { return }
        let layer = doc.layers.remove(at: from)
        doc.layers.insert(layer, at: to)
        push(.moveLayer(from, to))
        scheduleSave()
    }

    func moveActiveLayer(up: Bool) {
        let i = activeLayerIndex
        let j = up ? i + 1 : i - 1
        moveLayer(from: i, to: j)
    }

    // MARK: 실행 취소 / 다시 실행 / 지우기

    func undo() {
        guard let cmd = undoStack.popLast() else { return }
        applyInverse(cmd)
        redoStack.append(cmd)
        scheduleSave()
    }

    func redo() {
        guard let cmd = redoStack.popLast() else { return }
        applyForward(cmd)
        undoStack.append(cmd)
        scheduleSave()
    }

    func clearAll() {
        let prev = doc
        var blank = DrawingDoc.blank(width: doc.canvasW, height: doc.canvasH)
        blank.background = doc.background
        doc = blank
        undoStack.append(.clearAll(prev))
        redoStack = []
        liveStroke = nil
        scheduleSave()
    }

    // MARK: 저장·내보내기

    func renderImage() -> UIImage {
        DrawingRenderer.image(doc: doc, live: nil, scale: 2)
    }

    func prepareShare() {
        shareImage = renderImage()
    }

    func saveToPhotos(_ image: UIImage) {
        UIImageWriteToSavedPhotosAlbum(image, nil, nil, nil)
        click()
    }

    // MARK: 확대·이동

    func resetView() {
        zoom = 1
        offset = .zero
    }

    func zoomBy(_ factor: CGFloat) {
        zoom = min(8, max(0.4, zoom * factor))
    }

    // MARK: 내부

    private func push(_ cmd: DrawCommand) {
        undoStack.append(cmd)
        if undoStack.count > 80 { undoStack.removeFirst() }
        redoStack = []
    }

    private func applyInverse(_ cmd: DrawCommand) {
        switch cmd {
        case let .stroke(lid, stroke):
            guard let i = doc.layers.firstIndex(where: { $0.id == lid }) else { return }
            doc.layers[i].strokes.removeAll { $0.id == stroke.id }
        case let .unstroke(lid, stroke, idx):
            guard let i = doc.layers.firstIndex(where: { $0.id == lid }) else { return }
            let at = min(idx, doc.layers[i].strokes.count)
            doc.layers[i].strokes.insert(stroke, at: at)
        case let .raster(lid, old, _, bakedStrokes):
            guard let i = doc.layers.firstIndex(where: { $0.id == lid }) else { return }
            doc.layers[i].rasterPNG = old
            if let bakedStrokes {
                doc.layers[i].strokes = bakedStrokes
            }
        case let .addLayer(_, idx):
            if doc.layers.indices.contains(idx) {
                doc.layers.remove(at: idx)
                if !doc.layers.isEmpty {
                    doc.activeLayerID = doc.layers[min(idx, doc.layers.count - 1)].id
                }
            }
        case let .removeLayer(layer, idx):
            let at = min(idx, doc.layers.count)
            doc.layers.insert(layer, at: at)
            doc.activeLayerID = layer.id
        case let .moveLayer(from, to):
            moveLayerRaw(from: to, to: from)
        case let .visibility(id, prev):
            if let i = doc.layers.firstIndex(where: { $0.id == id }) {
                doc.layers[i].visible = prev
            }
        case let .background(old, _):
            doc.background = old
        case let .clearAll(prev):
            doc = prev
        }
    }

    private func applyForward(_ cmd: DrawCommand) {
        switch cmd {
        case let .stroke(lid, stroke):
            guard let i = doc.layers.firstIndex(where: { $0.id == lid }) else { return }
            doc.layers[i].strokes.append(stroke)
        case let .unstroke(lid, stroke, _):
            guard let i = doc.layers.firstIndex(where: { $0.id == lid }) else { return }
            doc.layers[i].strokes.removeAll { $0.id == stroke.id }
        case let .raster(lid, _, new, bakedStrokes):
            guard let i = doc.layers.firstIndex(where: { $0.id == lid }) else { return }
            doc.layers[i].rasterPNG = new
            if bakedStrokes != nil {
                doc.layers[i].strokes = []
            }
        case let .addLayer(layer, idx):
            let at = min(idx, doc.layers.count)
            doc.layers.insert(layer, at: at)
            doc.activeLayerID = layer.id
        case let .removeLayer(layer, _):
            doc.layers.removeAll { $0.id == layer.id }
            if !doc.layers.isEmpty {
                doc.activeLayerID = doc.layers[min(activeLayerIndex, doc.layers.count - 1)].id
            }
        case let .moveLayer(from, to):
            moveLayerRaw(from: from, to: to)
        case let .visibility(id, prev):
            if let i = doc.layers.firstIndex(where: { $0.id == id }) {
                doc.layers[i].visible = !prev
            }
        case let .background(_, new):
            doc.background = new
        case .clearAll:
            var blank = DrawingDoc.blank(width: doc.canvasW, height: doc.canvasH)
            blank.background = doc.background
            doc = blank
        }
    }

    private func moveLayerRaw(from: Int, to: Int) {
        guard from != to, doc.layers.indices.contains(from) else { return }
        let layer = doc.layers.remove(at: from)
        let clamped = min(max(0, to), doc.layers.count)
        doc.layers.insert(layer, at: clamped)
    }

    private func scheduleSave() {
        saveWork?.cancel()
        let work = DispatchWorkItem { [weak self] in self?.saveNow() }
        saveWork = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35, execute: work)
    }

    private func saveNow() {
        if let data = try? JSONEncoder().encode(doc) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    private func click() {
        AudioServicesPlaySystemSound(1104)
    }
}

// MARK: - 렌더러

enum DrawingRenderer {
    static func uiColor(_ hex: String, alpha: CGFloat = 1) -> UIColor {
        var s = hex
        if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt32(s, radix: 16) ?? 0
        return UIColor(
            red: CGFloat((v >> 16) & 0xff) / 255,
            green: CGFloat((v >> 8) & 0xff) / 255,
            blue: CGFloat(v & 0xff) / 255,
            alpha: alpha
        )
    }

    static func image(doc: DrawingDoc, live: DrawStroke?, scale: CGFloat) -> UIImage {
        let size = CGSize(width: doc.canvasW, height: doc.canvasH)
        let format = UIGraphicsImageRendererFormat()
        format.scale = scale
        format.opaque = true
        let renderer = UIGraphicsImageRenderer(size: size, format: format)
        return renderer.image { ctx in
            draw(in: ctx.cgContext, doc: doc, live: live, size: size)
        }
    }

    static func draw(in g: CGContext, doc: DrawingDoc, live: DrawStroke?, size: CGSize) {
        g.setFillColor(uiColor(doc.background).cgColor)
        g.fill(CGRect(origin: .zero, size: size))
        for (idx, layer) in doc.layers.enumerated() where layer.visible {
            if let data = layer.rasterPNG, let img = UIImage(data: data)?.cgImage {
                g.draw(img, in: CGRect(origin: .zero, size: size))
            }
            var strokes = layer.strokes
            if idx == (doc.layers.firstIndex(where: { $0.id == doc.activeLayerID }) ?? -1),
               let live {
                strokes.append(live)
            }
            for stroke in strokes {
                drawStroke(stroke, in: g)
            }
        }
    }

    static func drawStroke(_ stroke: DrawStroke, in g: CGContext) {
        guard let first = stroke.points.first else { return }
        g.saveGState()
        if stroke.brush == .eraser {
            g.setBlendMode(.clear)
            g.setStrokeColor(UIColor.black.cgColor)
        } else {
            g.setBlendMode(stroke.brush == .marker || stroke.brush == .brush ? .multiply : .normal)
            let c = uiColor(stroke.color, alpha: stroke.opacity)
            g.setStrokeColor(c.cgColor)
            g.setFillColor(c.cgColor)
        }
        g.setLineCap(.round)
        g.setLineJoin(.round)

        if stroke.points.count == 1 {
            let w = stroke.width * (0.35 + 0.65 * first.p)
            let r = w / 2
            g.fillEllipse(in: CGRect(x: first.x - r, y: first.y - r, width: w, height: w))
            g.restoreGState()
            return
        }

        switch stroke.brush {
        case .crayon:
            drawCrayon(stroke, in: g)
        case .pencil:
            drawVariable(stroke, in: g, softness: 0)
        case .brush:
            drawVariable(stroke, in: g, softness: 1)
        case .marker, .eraser, .fill:
            drawVariable(stroke, in: g, softness: 0)
        }
        g.restoreGState()
    }

    private static func drawVariable(_ stroke: DrawStroke, in g: CGContext, softness: Int) {
        let pts = stroke.points
        let ui = uiColor(stroke.color, alpha: stroke.opacity)
        for i in 1..<pts.count {
            let a = pts[i - 1], b = pts[i]
            let w = stroke.width * (0.35 + 0.65 * ((a.p + b.p) / 2))
            g.setLineWidth(max(0.5, w))
            if softness > 0 {
                g.setShadow(offset: .zero, blur: w * 0.35, color: ui.cgColor)
            }
            g.move(to: a.cg)
            g.addLine(to: b.cg)
            g.strokePath()
        }
    }

    private static func drawCrayon(_ stroke: DrawStroke, in g: CGContext) {
        let pts = stroke.points
        for i in 1..<pts.count {
            let a = pts[i - 1], b = pts[i]
            let midP = (a.p + b.p) / 2
            let w = stroke.width * (0.4 + 0.6 * midP)
            for k in -2...2 {
                let o = CGFloat(k) * (w * 0.18)
                g.setLineWidth(max(0.8, w * 0.35))
                g.setAlpha(stroke.opacity * (0.35 + CGFloat(3 - abs(k)) * 0.12))
                g.move(to: CGPoint(x: a.x + o, y: a.y - o * 0.3))
                g.addLine(to: CGPoint(x: b.x + o, y: b.y - o * 0.3))
                g.strokePath()
            }
            g.setAlpha(1)
        }
    }

    /// 래스터에 둥근 구멍을 내서 지우개처럼 보이게 해요
    static func punchHole(in data: Data?, at point: CGPoint, radius: CGFloat, canvas: CGSize) -> Data? {
        guard let data, let base = UIImage(data: data) else { return nil }
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: canvas, format: format)
        let img = renderer.image { ctx in
            base.draw(in: CGRect(origin: .zero, size: canvas))
            let g = ctx.cgContext
            g.setBlendMode(.clear)
            g.fillEllipse(in: CGRect(x: point.x - radius, y: point.y - radius,
                                     width: radius * 2, height: radius * 2))
        }
        return img.pngData()
    }

    /// 활성 레이어에 대한 간단 플러드 필 (캔버스 좌표)
    static func floodFill(doc: DrawingDoc, layerIndex: Int, at point: CGPoint, colorHex: String, opacity: CGFloat) -> Data? {
        let w = Int(doc.canvasW)
        let h = Int(doc.canvasH)
        guard w > 0, h > 0 else { return nil }
        let px = min(max(0, Int(point.x)), w - 1)
        let py = min(max(0, Int(point.y)), h - 1)

        // 현재 레이어만 래스터화 (배경 투명)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: w, height: h), format: format)
        let base = renderer.image { ctx in
            let g = ctx.cgContext
            g.clear(CGRect(x: 0, y: 0, width: w, height: h))
            let layer = doc.layers[layerIndex]
            if let data = layer.rasterPNG, let img = UIImage(data: data)?.cgImage {
                g.draw(img, in: CGRect(x: 0, y: 0, width: w, height: h))
            }
            for stroke in layer.strokes {
                drawStroke(stroke, in: g)
            }
        }

        guard let cg = base.cgImage else { return nil }
        let bytesPerPixel = 4
        let bytesPerRow = w * bytesPerPixel
        var pixels = [UInt8](repeating: 0, count: h * bytesPerRow)
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let ctx = CGContext(
            data: &pixels,
            width: w, height: h,
            bitsPerComponent: 8,
            bytesPerRow: bytesPerRow,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))

        let startIdx = (py * w + px) * 4
        let target = (pixels[startIdx], pixels[startIdx + 1], pixels[startIdx + 2], pixels[startIdx + 3])
        let fillUI = uiColor(colorHex, alpha: opacity)
        var fr: CGFloat = 0, fg: CGFloat = 0, fb: CGFloat = 0, fa: CGFloat = 0
        fillUI.getRed(&fr, green: &fg, blue: &fb, alpha: &fa)
        // premultipliedLast 비트맵이므로 RGB에 알파를 곱해요
        let na = UInt8((fa * 255).rounded())
        let nr = UInt8((fr * fa * 255).rounded())
        let ng = UInt8((fg * fa * 255).rounded())
        let nb = UInt8((fb * fa * 255).rounded())
        if target.0 == nr && target.1 == ng && target.2 == nb && target.3 == na { return nil }

        // 비슷한 투명/색이면 채움 (허용 오차)
        func match(_ i: Int) -> Bool {
            abs(Int(pixels[i]) - Int(target.0)) <= 8
                && abs(Int(pixels[i + 1]) - Int(target.1)) <= 8
                && abs(Int(pixels[i + 2]) - Int(target.2)) <= 8
                && abs(Int(pixels[i + 3]) - Int(target.3)) <= 8
        }

        var stack = [(px, py)]
        var visited = [Bool](repeating: false, count: w * h)
        while let (x, y) = stack.popLast() {
            let i = y * w + x
            if visited[i] { continue }
            let bi = i * 4
            guard match(bi) else { continue }
            visited[i] = true
            pixels[bi] = nr; pixels[bi + 1] = ng; pixels[bi + 2] = nb; pixels[bi + 3] = na
            if x > 0 { stack.append((x - 1, y)) }
            if x + 1 < w { stack.append((x + 1, y)) }
            if y > 0 { stack.append((x, y - 1)) }
            if y + 1 < h { stack.append((x, y + 1)) }
        }

        guard let out = ctx.makeImage() else { return nil }
        return UIImage(cgImage: out).pngData()
    }
}

