import SwiftUI
import UIKit

/// 도화지: 한 손가락·펜으로 그리고, 두 손가락으로 확대·이동합니다.
struct DrawingBoard: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        GeometryReader { geo in
            let fit = fitScale(in: geo.size)
            ZStack {
                Color.black.opacity(0.06)
                DrawingPaperView(store: store)
                    .frame(width: store.doc.canvasW, height: store.doc.canvasH)
                    .scaleEffect(fit * store.zoom)
                    .offset(store.offset)
                    .shadow(color: Color(hex: "#50321a").opacity(0.22), radius: 10, y: 6)
                DrawingTouchView(store: store, fitScale: fit)
            }
            .clipped()
        }
    }

    private func fitScale(in size: CGSize) -> CGFloat {
        let pad: CGFloat = 28
        let sx = (size.width - pad) / store.doc.canvasW
        let sy = (size.height - pad) / store.doc.canvasH
        return max(0.05, min(sx, sy))
    }
}

/// 저장된 선 + 지금 그리는 선을 보여 주는 종이
struct DrawingPaperView: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        Canvas { ctx, size in
            let scaleX = size.width / store.doc.canvasW
            let scaleY = size.height / store.doc.canvasH
            ctx.scaleBy(x: scaleX, y: scaleY)

            ctx.fill(
                Path(CGRect(x: 0, y: 0, width: store.doc.canvasW, height: store.doc.canvasH)),
                with: .color(Color(hex: store.doc.background))
            )

            for (idx, layer) in store.doc.layers.enumerated() where layer.visible {
                if let data = layer.rasterPNG, let ui = UIImage(data: data) {
                    ctx.draw(Image(uiImage: ui), in: CGRect(x: 0, y: 0, width: store.doc.canvasW, height: store.doc.canvasH))
                }
                var strokes = layer.strokes
                if idx == store.activeLayerIndex, let live = store.liveStroke {
                    strokes.append(live)
                }
                for stroke in strokes {
                    drawStroke(stroke, in: &ctx)
                }
            }
        }
        .background(Color.white)
        .clipShape(RoundedRectangle(cornerRadius: 4, style: .continuous))
    }

    private func drawStroke(_ stroke: DrawStroke, in ctx: inout GraphicsContext) {
        guard let first = stroke.points.first else { return }
        let color = Color(hex: stroke.color).opacity(stroke.opacity)

        if stroke.points.count == 1 {
            let w = stroke.width * (0.35 + 0.65 * first.p)
            let r = w / 2
            let circle = Path(ellipseIn: CGRect(x: first.x - r, y: first.y - r, width: w, height: w))
            ctx.fill(circle, with: .color(color))
            return
        }

        if stroke.brush == .marker || stroke.brush == .brush {
            ctx.blendMode = .multiply
        } else {
            ctx.blendMode = .normal
        }

        if stroke.brush == .crayon {
            for k in -2...2 {
                let o = CGFloat(k) * (stroke.width * 0.18)
                var path = Path()
                path.move(to: CGPoint(x: first.x + o, y: first.y - o * 0.3))
                for p in stroke.points.dropFirst() {
                    path.addLine(to: CGPoint(x: p.x + o, y: p.y - o * 0.3))
                }
                let alpha = stroke.opacity * (0.35 + CGFloat(3 - abs(k)) * 0.12)
                ctx.stroke(
                    path,
                    with: .color(Color(hex: stroke.color).opacity(alpha)),
                    style: StrokeStyle(lineWidth: max(0.8, stroke.width * 0.35), lineCap: .round, lineJoin: .round)
                )
            }
        } else {
            // 필압에 따라 구간마다 굵기 다르게
            for i in 1..<stroke.points.count {
                let a = stroke.points[i - 1], b = stroke.points[i]
                let w = stroke.width * (0.35 + 0.65 * ((a.p + b.p) / 2))
                var seg = Path()
                seg.move(to: a.cg)
                seg.addLine(to: b.cg)
                ctx.stroke(
                    seg,
                    with: .color(color),
                    style: StrokeStyle(lineWidth: max(0.5, w), lineCap: .round, lineJoin: .round)
                )
            }
        }
        ctx.blendMode = .normal
    }
}

/// 터치·펜 입력을 받는 투명 판
struct DrawingTouchView: UIViewRepresentable {
    @ObservedObject var store: DrawingStore
    var fitScale: CGFloat

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store)
    }

    func makeUIView(context: Context) -> DrawingTouchUIView {
        let v = DrawingTouchUIView()
        v.backgroundColor = .clear
        v.isMultipleTouchEnabled = true
        v.coordinator = context.coordinator
        return v
    }

    func updateUIView(_ uiView: DrawingTouchUIView, context: Context) {
        context.coordinator.store = store
        context.coordinator.fitScale = fitScale
        uiView.coordinator = context.coordinator
    }

    final class Coordinator: NSObject {
        var store: DrawingStore
        var fitScale: CGFloat = 1
        private var drawing = false
        private var activeTouch: UITouch?
        private var lastPinch: CGFloat = 1
        private var panStart: CGPoint = .zero
        private var offsetStart: CGSize = .zero

        init(store: DrawingStore) {
            self.store = store
        }

        func toCanvas(_ point: CGPoint, in view: UIView) -> CGPoint {
            let z = fitScale * store.zoom
            let cx = view.bounds.midX + store.offset.width
            let cy = view.bounds.midY + store.offset.height
            let x = (point.x - cx) / z + store.doc.canvasW / 2
            let y = (point.y - cy) / z + store.doc.canvasH / 2
            return CGPoint(x: x, y: y)
        }

        func pressure(of touch: UITouch) -> CGFloat {
            if touch.type == .stylus || touch.maximumPossibleForce > 0 {
                let maxF = max(touch.maximumPossibleForce, 0.0001)
                return max(0.08, min(1, touch.force / maxF))
            }
            // 마우스는 altitude/force가 없을 수 있어요
            return 1
        }

        func touchesBegan(_ touches: Set<UITouch>, in view: DrawingTouchUIView) {
            // activeTouches 에 이미 들어온 뒤라, 두 손가락 이상이면 그리기를 멈추고 확대·이동만 해요
            if view.trackedCount > 1 {
                cancelDraw()
                return
            }
            guard let touch = touches.first else { return }
            let p = toCanvas(touch.location(in: view), in: view)
            if store.brush == .fill {
                store.fill(at: p)
                return
            }
            drawing = true
            activeTouch = touch
            store.beginStroke(at: p, pressure: pressure(of: touch))
        }

        func touchesMoved(_ touches: Set<UITouch>, in view: DrawingTouchUIView) {
            if view.trackedCount >= 2 {
                cancelDraw()
                handleNav(in: view)
                return
            }
            guard drawing, let touch = activeTouch, touches.contains(touch) else {
                if view.trackedCount >= 2 { handleNav(in: view) }
                return
            }
            let p = toCanvas(touch.location(in: view), in: view)
            store.continueStroke(at: p, pressure: pressure(of: touch))
        }

        func touchesEnded(_ touches: Set<UITouch>, in view: DrawingTouchUIView) {
            if drawing, let touch = activeTouch, touches.contains(touch) {
                let p = toCanvas(touch.location(in: view), in: view)
                store.continueStroke(at: p, pressure: pressure(of: touch))
                store.endStroke()
                drawing = false
                activeTouch = nil
            }
            if view.trackedCount - touches.count < 2 {
                lastPinch = 1
            }
        }

        func touchesCancelled(_ touches: Set<UITouch>, in view: DrawingTouchUIView) {
            cancelDraw()
            lastPinch = 1
        }

        private func cancelDraw() {
            if drawing {
                store.cancelStroke()
                drawing = false
                activeTouch = nil
            }
        }

        private func handleNav(in view: DrawingTouchUIView) {
            let pts = view.currentPoints
            guard pts.count >= 2 else { return }
            let a = pts[0], b = pts[1]
            let mid = CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2)
            let dist = hypot(a.x - b.x, a.y - b.y)
            if lastPinch == 1 {
                lastPinch = max(dist, 1)
                panStart = mid
                offsetStart = store.offset
                return
            }
            let scale = dist / lastPinch
            store.zoom = min(8, max(0.4, store.zoom * scale))
            lastPinch = max(dist, 1)
            let dx = mid.x - panStart.x
            let dy = mid.y - panStart.y
            store.offset = CGSize(width: offsetStart.width + dx, height: offsetStart.height + dy)
            panStart = mid
            offsetStart = store.offset
        }
    }
}

final class DrawingTouchUIView: UIView {
    weak var coordinator: DrawingTouchView.Coordinator?
    private(set) var activeTouches = Set<UITouch>()

    var trackedCount: Int { activeTouches.count }

    var currentPoints: [CGPoint] {
        activeTouches.map { $0.location(in: self) }
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        activeTouches.formUnion(touches)
        coordinator?.touchesBegan(touches, in: self)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        coordinator?.touchesMoved(touches, in: self)
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        coordinator?.touchesEnded(touches, in: self)
        activeTouches.subtract(touches)
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        coordinator?.touchesCancelled(touches, in: self)
        activeTouches.subtract(touches)
    }
}
