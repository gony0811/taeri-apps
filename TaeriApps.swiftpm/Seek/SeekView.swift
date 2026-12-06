import SwiftUI
import UIKit

// MARK: - 카메라 (확대·이동)

final class SeekCamera: NSObject, ObservableObject {
    private(set) var origin = CGPoint.zero
    private(set) var zoom: CGFloat = 1
    private(set) var view = CGSize(width: 1, height: 1)
    private var world = CGSize(width: 1, height: 1)
    private var velocity = CGPoint.zero
    private var flight: (c0: CGPoint, z0: CGFloat, c1: CGPoint, z1: CGFloat, start: CFTimeInterval, dur: Double)?
    private var link: CADisplayLink?

    let maxZoom: CGFloat = 2.6
    var minZoom: CGFloat { max(view.width / world.width, view.height / world.height) }

    var center: CGPoint { pt(origin.x + view.width / 2 / zoom, origin.y + view.height / 2 / zoom) }

    func configure(world: CGSize, view: CGSize, center c: CGPoint?, zoom z: CGFloat?) {
        guard view.width > 0, view.height > 0 else { return }
        let keep = center
        let sameWorld = self.world == world
        self.world = world
        self.view = view
        zoom = clampZ(z ?? zoom)
        let cc = c ?? (sameWorld ? keep : pt(world.width / 2, world.height / 2))
        origin = pt(cc.x - view.width / 2 / zoom, cc.y - view.height / 2 / zoom)
        clamp()
    }

    func toWorld(_ p: CGPoint) -> CGPoint { pt(origin.x + p.x / zoom, origin.y + p.y / zoom) }

    func pan(_ d: CGPoint) {
        stop()
        origin.x -= d.x / zoom
        origin.y -= d.y / zoom
        clamp()
    }

    func pinch(_ s: CGFloat, at p: CGPoint) {
        stop()
        let w = toWorld(p)
        zoom = clampZ(zoom * s)
        origin = pt(w.x - p.x / zoom, w.y - p.y / zoom)
        clamp()
    }

    func fling(_ v: CGPoint) {
        guard hypot(v.x, v.y) > 80 else { return }
        velocity = v
        startLink()
    }

    func fly(to c: CGPoint, zoom z: CGFloat, duration: Double = 0.9) {
        velocity = .zero
        flight = (center, zoom, c, clampZ(z), CACurrentMediaTime(), duration)
        startLink()
    }

    func stop() {
        velocity = .zero
        flight = nil
        link?.invalidate()
        link = nil
    }

    private func startLink() {
        guard link == nil else { return }
        let l = CADisplayLink(target: self, selector: #selector(step(_:)))
        l.add(to: .main, forMode: .common)
        link = l
    }

    @objc private func step(_ l: CADisplayLink) {
        if let f = flight {
            let k = min(1, (CACurrentMediaTime() - f.start) / f.dur)
            let e = CGFloat(k < 0.5 ? 2 * k * k : 1 - pow(-2 * k + 2, 2) / 2)
            zoom = f.z0 + (f.z1 - f.z0) * e
            let c = pt(f.c0.x + (f.c1.x - f.c0.x) * e, f.c0.y + (f.c1.y - f.c0.y) * e)
            origin = pt(c.x - view.width / 2 / zoom, c.y - view.height / 2 / zoom)
            clamp()
            if k >= 1 { flight = nil }
        } else if velocity != .zero {
            let dt = CGFloat(max(l.duration, 1.0 / 120))
            origin.x -= velocity.x * dt / zoom
            origin.y -= velocity.y * dt / zoom
            clamp()
            let decay = CGFloat(exp(-Double(dt) * 4.5))
            velocity = pt(velocity.x * decay, velocity.y * decay)
            if hypot(velocity.x, velocity.y) < 12 { velocity = .zero }
        }
        if flight == nil && velocity == .zero {
            link?.invalidate()
            link = nil
        }
    }

    private func clampZ(_ z: CGFloat) -> CGFloat { min(maxZoom, max(minZoom, z)) }

    private func clamp() {
        let vw = view.width / zoom
        let vh = view.height / zoom
        origin.x = vw >= world.width ? (world.width - vw) / 2 : min(max(0, origin.x), world.width - vw)
        origin.y = vh >= world.height ? (world.height - vh) / 2 : min(max(0, origin.y), world.height - vh)
    }
}

/// 손가락 움직임을 받는 투명한 판 (한 손가락 끌기, 두 손가락 벌리기, 톡 누르기)
struct GestureCatcher: UIViewRepresentable {
    var onPan: (CGPoint) -> Void
    var onPanEnd: (CGPoint) -> Void
    var onPinch: (CGFloat, CGPoint) -> Void
    var onTap: (CGPoint) -> Void

    func makeCoordinator() -> Coordinator { Coordinator() }

    func makeUIView(context: Context) -> UIView {
        let v = UIView()
        v.backgroundColor = .clear
        v.isMultipleTouchEnabled = true
        let c = context.coordinator
        let pan = UIPanGestureRecognizer(target: c, action: #selector(Coordinator.pan(_:)))
        pan.maximumNumberOfTouches = 2
        let pinch = UIPinchGestureRecognizer(target: c, action: #selector(Coordinator.pinch(_:)))
        let tap = UITapGestureRecognizer(target: c, action: #selector(Coordinator.tap(_:)))
        for g in [pan, pinch, tap] as [UIGestureRecognizer] {
            g.delegate = c
            v.addGestureRecognizer(g)
        }
        return v
    }

    func updateUIView(_ v: UIView, context: Context) {
        context.coordinator.parent = self
    }

    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        var parent: GestureCatcher?
        private var pinching = false

        @objc func pan(_ g: UIPanGestureRecognizer) {
            switch g.state {
            case .began, .changed:
                let d = g.translation(in: g.view)
                g.setTranslation(.zero, in: g.view)
                parent?.onPan(d)
            case .ended:
                if !pinching { parent?.onPanEnd(g.velocity(in: g.view)) }
            default:
                break
            }
        }

        @objc func pinch(_ g: UIPinchGestureRecognizer) {
            switch g.state {
            case .began, .changed:
                pinching = true
                parent?.onPinch(g.scale, g.location(in: g.view))
                g.scale = 1
            default:
                pinching = false
            }
        }

        @objc func tap(_ g: UITapGestureRecognizer) {
            if g.state == .ended { parent?.onTap(g.location(in: g.view)) }
        }

        func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool {
            true
        }
    }
}

// MARK: - 숨은그림 찾기 화면

struct SeekView: View {
    @StateObject private var store = SeekStore()
    @StateObject private var cam = SeekCamera()

    var body: some View {
        ZStack {
            Color.seekPaper.ignoresSafeArea()
            VStack(spacing: 0) {
                SeekTopBar(store: store)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                GeometryReader { g in
                    ZStack(alignment: .top) {
                        SeekCanvas(store: store, cam: cam)
                        GestureCatcher(
                            onPan: { cam.pan($0) },
                            onPanEnd: { cam.fling($0) },
                            onPinch: { cam.pinch($0, at: $1) },
                            onTap: { store.tap(cam.toWorld($0), zoom: cam.zoom) }
                        )
                        if let id = store.selected, let i = store.scene.targets.firstIndex(where: { $0.id == id }) {
                            HintBubble(store: store, index: i) { box in
                                cam.fly(to: pt(box.midX, box.midY), zoom: max(cam.zoom, 0.9))
                            }
                            .padding(.top, 12)
                            .padding(.horizontal, 16)
                            .transition(.move(edge: .top).combined(with: .opacity))
                        }
                        ZoomButtons(cam: cam)
                            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                            .padding(14)
                    }
                    .clipped()
                    .onAppear {
                        cam.configure(world: store.scene.size, view: g.size, center: store.scene.start, zoom: 0.8)
                    }
                    .onChange(of: g.size) { s in
                        cam.configure(world: store.scene.size, view: s, center: nil, zoom: nil)
                    }
                    .onChange(of: store.sceneIndex) { _ in
                        cam.configure(world: store.scene.size, view: g.size, center: store.scene.start, zoom: 0.8)
                    }
                }
                SeekTargetBar(store: store)
            }
            if store.showCheer {
                SeekCheer(store: store)
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.2), value: store.selected)
        .animation(.easeOut(duration: 0.25), value: store.showCheer)
        .sheet(isPresented: $store.showPicker) {
            SeekPicker(store: store)
        }
        .onDisappear { cam.stop() }
    }
}

struct SeekCanvas: View {
    @ObservedObject var store: SeekStore
    let cam: SeekCamera

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 60, paused: false)) { tl in
            Canvas { ctx, size in
                SeekRender.draw(ctx, store.scene, store.snapshot, origin: cam.origin, zoom: cam.zoom,
                                view: size, t: SeekClock.t(tl.date))
            }
        }
        .background(Color.seekPaper)
    }
}

struct ZoomButtons: View {
    let cam: SeekCamera

    var body: some View {
        VStack(spacing: 10) {
            button("plus.magnifyingglass", "크게 보기") { cam.fly(to: cam.center, zoom: cam.zoom * 1.6, duration: 0.35) }
            button("minus.magnifyingglass", "작게 보기") { cam.fly(to: cam.center, zoom: cam.zoom / 1.6, duration: 0.35) }
        }
    }

    private func button(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 24, weight: .bold))
                .foregroundColor(.ink)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color.white.opacity(0.92)))
                .shadow(color: .black.opacity(0.18), radius: 3, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - 위쪽 줄

struct SeekTopBar: View {
    @ObservedObject var store: SeekStore

    var body: some View {
        HStack(spacing: 12) {
            HomeButton()
            Text(store.scene.title)
                .font(seekFont(28, .heavy))
                .foregroundColor(.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer(minLength: 4)
            HStack(spacing: 6) {
                Image(systemName: "star.fill").foregroundColor(Pal.yellow)
                Text("\(store.foundHere.count) / \(store.scene.targets.count)")
                    .foregroundColor(.ink)
            }
            .font(seekFont(20))
            .padding(.horizontal, 14)
            .padding(.vertical, 8)
            .background(Capsule().fill(Color.white))
            .shadow(color: .black.opacity(0.1), radius: 2, y: 1)
            Button {
                store.showPicker = true
            } label: {
                Label("다른 곳", systemImage: "map.fill")
                    .font(seekFont(18))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Pal.blue))
                    .background(Capsule().fill(Pal.c("#2b6ea8")).offset(y: 3))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - 아래쪽 찾을 목록

struct FigureThumb: View {
    let fig: Figure
    var scale: CGFloat = 1

    var body: some View {
        Canvas { ctx, size in
            let s0 = min((size.width - 6) / fig.size.width, (size.height - 6) / fig.size.height, 1.8) * scale
            let c = ctx.moved(size.width / 2, size.height / 2 + fig.size.height * s0 / 2, scale: s0)
            fig.art(c, 0.3)
        }
    }
}

struct SeekTargetBar: View {
    @ObservedObject var store: SeekStore

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 10) {
                ForEach(store.scene.targets, id: \.id) { tg in
                    TargetCard(target: tg, found: store.foundHere.contains(tg.id), selected: store.selected == tg.id) {
                        store.select(tg.id)
                    }
                }
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
        }
        .frame(height: 128)
        .background(
            Color.desk
                .overlay(alignment: .top) { Color.deskEdge.frame(height: 3) }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

struct TargetCard: View {
    let target: Target
    let found: Bool
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                FigureThumb(fig: target.sprite.fig)
                    .frame(width: 70, height: 62)
                    .opacity(found ? 0.55 : 1)
                Text(target.name)
                    .font(seekFont(13))
                    .foregroundColor(.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.8)
                    .frame(width: 88, height: 34)
            }
            .frame(width: 96, height: 106)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(found ? Pal.c("#e3f3d6") : Color.white))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(selected ? Pal.orange : Color.clear, lineWidth: 4)
            )
            .overlay(alignment: .topTrailing) {
                if found {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundColor(Pal.c("#4caf50"))
                        .background(Circle().fill(Color.white))
                        .offset(x: 6, y: -6)
                }
            }
            .shadow(color: .black.opacity(0.12), radius: 0, y: 3)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(target.name + (found ? ", 찾았어요" : ""))
    }
}

// MARK: - 힌트 말풍선

struct HintBubble: View {
    @ObservedObject var store: SeekStore
    let index: Int
    let go: (CGRect) -> Void

    var body: some View {
        let tg = store.scene.targets[index]
        let found = store.foundHere.contains(tg.id)
        HStack(spacing: 14) {
            FigureThumb(fig: tg.sprite.fig)
                .frame(width: 56, height: 56)
            VStack(alignment: .leading, spacing: 4) {
                Text(tg.name)
                    .font(seekFont(22, .heavy))
                    .foregroundColor(.ink)
                Text(found ? "찾았어요! 정말 잘했어요 ⭐" : tg.hint)
                    .font(seekFont(17))
                    .foregroundColor(.soft)
            }
            Spacer(minLength: 8)
            Button {
                store.showHint(tg.id)
                go(store.scene.targetBox(index, SeekClock.t()))
            } label: {
                Label(found ? "보러 가기" : "어디쯤?", systemImage: found ? "eye.fill" : "lightbulb.fill")
                    .font(seekFont(18))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Pal.orange))
            }
            .buttonStyle(.plain)
            Button {
                store.selected = nil
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.soft)
                    .frame(width: 40, height: 40)
            }
            .buttonStyle(.plain)
            .accessibilityLabel("닫기")
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .frame(maxWidth: 640)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Color.white))
        .shadow(color: .black.opacity(0.18), radius: 8, y: 4)
    }
}

// MARK: - 장소 고르기

struct SeekPicker: View {
    @ObservedObject var store: SeekStore

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("어디에서 찾아볼까?")
                    .font(seekFont(32, .heavy))
                    .foregroundColor(.ink)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 300), spacing: 18)], spacing: 18) {
                    ForEach(Array(store.scenes.enumerated()), id: \.offset) { i, s in
                        sceneCard(i, s)
                    }
                }
            }
            .padding(28)
        }
        .background(Color.card.ignoresSafeArea())
    }

    private func sceneCard(_ i: Int, _ s: SeekScene) -> some View {
        let n = store.foundCount(s)
        let done = n >= s.targets.count
        return Button {
            store.choose(i)
        } label: {
            VStack(alignment: .leading, spacing: 8) {
                Canvas { ctx, size in
                    let z = max(size.width / s.size.width, size.height / s.size.height)
                    let o = pt((s.size.width - size.width / z) / 2, (s.size.height - size.height / z) / 2)
                    SeekRender.draw(ctx, s, SeekSnapshot(), origin: o, zoom: z, view: size, t: 1, effects: false)
                }
                .aspectRatio(1.5, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(s.title)
                            .font(seekFont(21, .heavy))
                            .foregroundColor(.ink)
                        Text(s.blurb)
                            .font(seekFont(14))
                            .foregroundColor(.soft)
                            .lineLimit(1)
                    }
                    Spacer()
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(done ? "다 찾았어요 ★" : "\(n) / \(s.targets.count)")
                            .font(seekFont(17))
                            .foregroundColor(done ? Pal.orange : .soft)
                        Text(String(repeating: "★", count: max(1, min(3, s.difficulty))) + " 난이도")
                            .font(seekFont(13))
                            .foregroundColor(Pal.orange.opacity(0.9))
                    }
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color.white))
            .overlay(
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .stroke(i == store.sceneIndex ? Pal.blue : Color.clear, lineWidth: 4)
            )
            .shadow(color: .black.opacity(0.1), radius: 0, y: 3)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 다 찾았을 때

struct SeekCheer: View {
    @ObservedObject var store: SeekStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("와! 다 찾았어요!")
                    .font(seekFont(46, .heavy))
                    .foregroundColor(Pal.blue)
                Text("태리 최고! \(store.scene.title)에서 숨은 그림 \(store.scene.targets.count)개를 모두 찾았어요.")
                    .font(seekFont(19))
                    .foregroundColor(.ink)
                    .multilineTextAlignment(.center)
                HStack(spacing: 12) {
                    Button("더 둘러보기") { store.showCheer = false }
                        .buttonStyle(PillButton())
                    Button("처음부터 다시") { store.restart() }
                        .buttonStyle(PillButton())
                    Button("다른 곳 가기") {
                        store.showCheer = false
                        store.showPicker = true
                    }
                    .buttonStyle(PillButton(main: true))
                }
            }
            .padding(30)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color.card))
            .frame(maxWidth: 620)
            .padding(24)
            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
    }
}
