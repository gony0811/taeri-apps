import SwiftUI
import AudioToolbox

// MARK: - 그림 속 하나하나

enum Motion {
    case none
    /// 좌우로 왔다 갔다 (range: 한쪽 거리, speed: 초당 거리)
    case walk(range: CGFloat, speed: CGFloat)
    /// 화면 끝에서 끝까지 계속 (자동차). 음수면 왼쪽으로
    case loop(speed: CGFloat)
    case hop
    case bob
    case fly(range: CGFloat, speed: CGFloat)
}

struct Sprite {
    var fig: Figure
    var pos: CGPoint
    var scale: CGFloat = 1
    var flip = false
    /// 바닥보다 위에 그리기 (나무 위의 새 등). 그리는 순서는 pos.y 그대로
    var lift: CGFloat = 0
    var motion: Motion = .none
    var phase: Double = 0
    /// 누르면 폴짝 뛰는지
    var pokable = false

    /// 시각 t에서의 발밑 위치와 뒤집기
    func place(_ t: Double, worldWidth: CGFloat) -> (CGPoint, Bool) {
        var p = CGPoint(x: pos.x, y: pos.y - lift)
        var f = flip
        switch motion {
        case .none:
            break
        case let .walk(range, speed), let .fly(range, speed):
            guard range > 0 else { break }
            let period = Double(4 * range / max(speed, 1))
            let u = (t / period + phase).truncatingRemainder(dividingBy: 1)
            let tri = u < 0.5 ? 4 * u - 1 : 3 - 4 * u
            p.x += range * CGFloat(tri)
            f = u >= 0.5
            if case .fly = motion {
                p.y += CGFloat(sin(t * 2.5 + phase * 6)) * 14
            }
        case .loop(let speed):
            let span = worldWidth + 300
            var x = (pos.x + speed * CGFloat(t)).truncatingRemainder(dividingBy: span)
            if x < 0 { x += span }
            p.x = x - 150
            f = speed < 0
        case .hop:
            p.y -= abs(CGFloat(sin(t * 4 + phase * 6))) * 10
        case .bob:
            p.y += CGFloat(sin(t * 2 + phase * 6)) * 2
        }
        return (p, f)
    }

    func box(at p: CGPoint) -> CGRect {
        let w = fig.size.width * scale
        let h = fig.size.height * scale
        return CGRect(x: p.x - w / 2, y: p.y - h, width: w, height: h)
    }

    /// 움직이는 범위 전체를 덮는 사각형
    func area(worldWidth: CGFloat) -> CGRect {
        var b = box(at: CGPoint(x: pos.x, y: pos.y - lift))
        switch motion {
        case let .walk(range, _):
            b = b.insetBy(dx: -range, dy: 0)
        case let .fly(range, _):
            b = b.insetBy(dx: -range, dy: -16)
        case .loop:
            b = CGRect(x: -200, y: b.minY, width: worldWidth + 400, height: b.height)
        case .hop:
            b = b.insetBy(dx: 0, dy: -10)
        default:
            break
        }
        return b
    }
}

// MARK: - 숨는 곳 (눌러서 열기)

enum HideKind {
    case bush(CGFloat, Color)
    case door(Color)
    case tent(Color)
    case box
    case snowPile(CGFloat)
    case gift(Color)
    case igloo
    /// 보물 상자 (바닷가·놀이공원)
    case chest
    /// 큰 조개 (바닷가)
    case shell(CGFloat)
    /// 건초 더미 (농장)
    case hay
    /// 무대 커튼 (놀이공원)
    case curtain(Color)
}

struct HideArt {
    let closed: Art
    let back: Art?
    let front: Art
    let size: CGSize
    /// 안에 있는 것이 서는 자리
    let occ: CGPoint

    static func make(_ k: HideKind) -> HideArt {
        switch k {
        case let .bush(w, c):
            let b = Draw.bush(w, c, berries: Pal.red)
            return HideArt(closed: b.art, back: nil, front: { ctx, t in
                b.art(ctx.moved(-w * 0.5, 4, scale: 0.6), t)
                b.art(ctx.moved(w * 0.5, 4, scale: 0.6), t)
            }, size: b.size, occ: pt(0, -2))
        case let .snowPile(w):
            let b = Draw.snowPile(w)
            return HideArt(closed: b.art, back: nil, front: { ctx, t in
                b.art(ctx.moved(-w * 0.5, 2, scale: 0.6), t)
                b.art(ctx.moved(w * 0.5, 2, scale: 0.6), t)
            }, size: b.size, occ: pt(0, -2))
        case let .door(c):
            return HideArt(closed: Draw.doorPanel(c), back: Draw.doorway(), front: Draw.doorOpen(c),
                           size: CGSize(width: Draw.doorW + 6, height: Draw.doorH + 4), occ: pt(0, -1))
        case let .tent(c):
            return HideArt(closed: Draw.tentBody(c, open: false), back: Draw.tentBody(c, open: true),
                           front: Draw.tentFlaps(c), size: CGSize(width: 96, height: 72), occ: pt(4, -1))
        case .box:
            let closed = Draw.box(open: false)
            let open = Draw.box(open: true)
            return HideArt(closed: { ctx, t in closed.back(ctx, t); closed.front(ctx, t) },
                           back: open.back, front: open.front, size: CGSize(width: 54, height: 42), occ: pt(0, -10))
        case let .gift(c):
            let closed = Draw.gift(c, open: false)
            let open = Draw.gift(c, open: true)
            return HideArt(closed: { ctx, t in closed.back(ctx, t); closed.front(ctx, t) },
                           back: open.back, front: open.front, size: CGSize(width: 50, height: 46), occ: pt(0, -10))
        case .igloo:
            return HideArt(closed: Draw.igloo(open: false), back: Draw.igloo(open: true),
                           front: { _, _ in }, size: CGSize(width: 124, height: 72), occ: pt(0, 2))
        case .chest:
            let closed = Draw.chest(open: false)
            let open = Draw.chest(open: true)
            return HideArt(closed: { ctx, t in closed.back(ctx, t); closed.front(ctx, t) },
                           back: open.back, front: open.front, size: CGSize(width: 64, height: 48), occ: pt(0, -12))
        case let .shell(w):
            let closed = Draw.giantShell(w, open: false)
            let open = Draw.giantShell(w, open: true)
            return HideArt(closed: closed.art, back: open.art, front: { _, _ in },
                           size: closed.size, occ: pt(0, -w * 0.12))
        case .hay:
            let closed = Draw.hayBale(open: false)
            let open = Draw.hayBale(open: true)
            return HideArt(closed: closed.art, back: open.art, front: { _, _ in },
                           size: closed.size, occ: pt(0, -6))
        case let .curtain(c):
            return HideArt(closed: Draw.stageCurtain(c, open: false),
                           back: Draw.stageCurtain(c, open: true),
                           front: { _, _ in }, size: CGSize(width: 110, height: 90), occ: pt(0, -4))
        }
    }
}

struct Hideout {
    let id: String
    let art: HideArt
    let pos: CGPoint
    var occScale: CGFloat = 1
    var decoy: Figure? = nil

    var box: CGRect {
        CGRect(x: pos.x - art.size.width / 2, y: pos.y - art.size.height, width: art.size.width, height: art.size.height)
    }
}

struct Target {
    let id: String
    let name: String
    let hint: String
    var sprite: Sprite
    /// 숨는 곳 id. 그곳을 열어야 보여요
    var inside: String?
}

enum Layer {
    case sprite(Int)
    case hide(Int)
    case target(Int)
}

struct SeekScene: Identifiable {
    let id: String
    let title: String
    /// 장소 고르기 카드에 보이는 한 줄 소개
    let blurb: String
    /// 1 = 아주 쉬움 … 3 = 조금 더 찾아보기 (아이용 단계 표기)
    let difficulty: Int
    let size: CGSize
    let start: CGPoint
    let background: (GraphicsContext, Double, CGRect) -> Void
    let overlay: ((GraphicsContext, Double, CGRect) -> Void)?
    let sprites: [Sprite]
    let hideouts: [Hideout]
    let targets: [Target]
    let order: [Layer]

    func hideout(_ id: String) -> Hideout? { hideouts.first { $0.id == id } }

    /// 목표물이 지금 그려지는 곳 (위치, 크기, 뒤집기)
    func targetPlace(_ i: Int, _ t: Double) -> (CGPoint, CGFloat, Bool) {
        let tg = targets[i]
        if let hid = tg.inside, let h = hideout(hid) {
            return (pt(h.pos.x + h.art.occ.x, h.pos.y + h.art.occ.y), tg.sprite.scale * h.occScale, false)
        }
        let (p, f) = tg.sprite.place(t + tg.sprite.phase * 10, worldWidth: size.width)
        return (p, tg.sprite.scale, f)
    }

    func targetBox(_ i: Int, _ t: Double) -> CGRect {
        let (p, s, _) = targetPlace(i, t)
        let sz = targets[i].sprite.fig.size
        return CGRect(x: p.x - sz.width * s / 2, y: p.y - sz.height * s, width: sz.width * s, height: sz.height * s)
    }
}

// MARK: - 장면 만들기 도우미

final class SceneBuilder {
    var rng: SeededRNG
    let size: CGSize
    private(set) var sprites: [Sprite] = []
    private(set) var hideouts: [Hideout] = []
    private(set) var targets: [Target] = []
    private var keepClear: [CGRect] = []
    private var feet: [(CGPoint, CGFloat)] = []

    init(seed: UInt64, size: CGSize) {
        rng = SeededRNG(seed: seed)
        self.size = size
    }

    /// 꾸밈 하나 (겹침 검사 없이)
    func add(_ s: Sprite) {
        sprites.append(s)
        feet.append((s.pos, s.fig.size.width * s.scale * 0.45))
    }

    func target(_ id: String, _ name: String, _ hint: String, _ s: Sprite, inside: String? = nil) {
        targets.append(Target(id: id, name: name, hint: hint, sprite: s, inside: inside))
        if inside == nil {
            keepClear.append(s.area(worldWidth: size.width).insetBy(dx: -16, dy: -14))
            feet.append((s.pos, s.fig.size.width * s.scale * 0.5))
        }
    }

    func hide(_ id: String, _ kind: HideKind, at p: CGPoint, occScale: CGFloat = 1, decoy: Figure? = nil) {
        let h = Hideout(id: id, art: HideArt.make(kind), pos: p, occScale: occScale, decoy: decoy)
        hideouts.append(h)
        keepClear.append(h.box.insetBy(dx: -14, dy: -40))
        feet.append((p, h.art.size.width * 0.5))
    }

    func fits(_ s: Sprite, gap: CGFloat) -> Bool {
        let b = s.area(worldWidth: size.width)
        for r in keepClear where r.intersects(b) { return false }
        let fr = s.fig.size.width * s.scale * 0.45
        for (p, r) in feet {
            let dx = p.x - s.pos.x
            let dy = (p.y - s.pos.y) * 1.8
            if (dx * dx + dy * dy).squareRoot() < r + fr + gap { return false }
        }
        return true
    }

    /// 무작위 자리에 n개 흩어 놓기 (겹치지 않게)
    func scatter(_ n: Int, in area: CGRect, gap: CGFloat = 6,
                 where ok: (CGPoint) -> Bool = { _ in true },
                 make: (inout SeededRNG, CGPoint) -> Sprite) {
        for _ in 0..<n {
            for _ in 0..<40 {
                let p = pt(rng.r(area.minX, area.maxX), rng.r(area.minY, area.maxY))
                guard ok(p) else { continue }
                let s = make(&rng, p)
                if fits(s, gap: gap) {
                    add(s)
                    break
                }
            }
        }
    }

    func build(id: String, title: String, blurb: String, difficulty: Int = 1, start: CGPoint,
               background: @escaping (GraphicsContext, Double, CGRect) -> Void,
               overlay: ((GraphicsContext, Double, CGRect) -> Void)? = nil) -> SeekScene {
        var items: [(CGFloat, Layer)] = []
        for (i, s) in sprites.enumerated() { items.append((s.pos.y, .sprite(i))) }
        for (i, h) in hideouts.enumerated() { items.append((h.pos.y, .hide(i))) }
        for (i, tg) in targets.enumerated() where tg.inside == nil { items.append((tg.sprite.pos.y, .target(i))) }
        let order = items.enumerated().sorted { a, b in
            a.element.0 == b.element.0 ? a.offset < b.offset : a.element.0 < b.element.0
        }.map { $0.element.1 }
        return SeekScene(id: id, title: title, blurb: blurb, difficulty: difficulty, size: size, start: start,
                         background: background, overlay: overlay,
                         sprites: sprites, hideouts: hideouts, targets: targets, order: order)
    }
}

// MARK: - 놀이 상태

struct SeekSnapshot {
    var found: Set<String> = []
    var open: Set<String> = []
    var pokes: [String: Double] = [:]
    var finds: [String: Double] = [:]
    var hint: (id: String, time: Double)? = nil
}

final class SeekStore: ObservableObject {
    let scenes: [SeekScene] = SeekScenes.all

    @Published var sceneIndex: Int
    @Published private(set) var found: [String: Set<String>] = [:]
    @Published private(set) var open: Set<String> = []
    @Published var selected: String? = nil
    @Published var showPicker = false
    @Published var showCheer = false

    private var pokes: [String: Double] = [:]
    private var finds: [String: Double] = [:]
    private var hint: (id: String, time: Double)? = nil

    private let foundKey = "seek-found"
    private let lastKey = "seek-last"

    init() {
        let d = UserDefaults.standard
        if let data = d.data(forKey: foundKey),
           let s = try? JSONDecoder().decode([String: [String]].self, from: data) {
            found = s.mapValues { Set($0) }
        }
        let last = d.string(forKey: lastKey)
        sceneIndex = scenes.firstIndex { $0.id == last } ?? 0
        // 시험용: defaults write … seek-show-picker -bool true
        if d.bool(forKey: "seek-show-picker") {
            showPicker = true
            d.set(false, forKey: "seek-show-picker")
        }
        openFoundHideouts()
    }

    var scene: SeekScene { scenes[sceneIndex] }
    var foundHere: Set<String> { found[scene.id] ?? [] }

    func foundCount(_ s: SeekScene) -> Int { (found[s.id] ?? []).count }

    var snapshot: SeekSnapshot {
        SeekSnapshot(found: foundHere, open: open, pokes: pokes, finds: finds, hint: hint)
    }

    // MARK: 장소

    func choose(_ i: Int) {
        sceneIndex = i
        selected = nil
        hint = nil
        pokes = [:]
        finds = [:]
        showPicker = false
        showCheer = false
        openFoundHideouts()
        UserDefaults.standard.set(scene.id, forKey: lastKey)
    }

    func restart() {
        found[scene.id] = []
        save()
        choose(sceneIndex)
        open = []
    }

    private func openFoundHideouts() {
        let f = found[scene.id] ?? []
        open = Set(scene.targets.filter { f.contains($0.id) }.compactMap { $0.inside })
    }

    // MARK: 힌트

    func select(_ id: String) {
        selected = selected == id ? nil : id
        click()
    }

    func showHint(_ id: String) {
        hint = (id, SeekClock.t())
    }

    // MARK: 누르기

    /// 그림 속 한 점을 눌렀어요 (월드 좌표)
    func tap(_ p: CGPoint, zoom: CGFloat) {
        let t = SeekClock.t()
        let s = scene
        let here = foundHere
        let pad = max(8, 20 / zoom)

        // 1) 아직 못 찾은 목표물
        var best: (Int, CGFloat)? = nil
        for i in s.targets.indices {
            let tg = s.targets[i]
            if let hid = tg.inside, !open.contains(hid) { continue }
            let b = s.targetBox(i, t).insetBy(dx: -pad, dy: -pad)
            guard b.contains(p) else { continue }
            var d = hypot(b.midX - p.x, b.midY - p.y)
            if here.contains(tg.id) { d += 10000 }
            if best == nil || d < best!.1 { best = (i, d) }
        }
        if let (i, _) = best {
            let tg = s.targets[i]
            finds[tg.id] = t
            if !here.contains(tg.id) {
                var f = here
                f.insert(tg.id)
                found[s.id] = f
                selected = nil
                save()
                AudioServicesPlaySystemSound(1016)
                if f.count == s.targets.count {
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        self.showCheer = true
                        AudioServicesPlaySystemSound(1025)
                    }
                }
            } else {
                click()
            }
            objectWillChange.send()
            return
        }

        // 2) 숨는 곳 열고 닫기
        var hit: Hideout? = nil
        for h in s.hideouts where h.box.insetBy(dx: -6 / zoom, dy: -6 / zoom).contains(p) {
            if hit == nil || h.pos.y > hit!.pos.y { hit = h }
        }
        if let h = hit {
            if open.contains(h.id) { open.remove(h.id) } else { open.insert(h.id) }
            pokes["h:" + h.id] = t
            AudioServicesPlaySystemSound(1105)
            return
        }

        // 3) 사람·동물은 폴짝
        var poke: (Int, CGFloat)? = nil
        for (i, sp) in s.sprites.enumerated() where sp.pokable {
            let (pp, _) = sp.place(t + sp.phase * 10, worldWidth: s.size.width)
            let b = sp.box(at: pp).insetBy(dx: -4 / zoom, dy: -4 / zoom)
            if b.contains(p), poke == nil || sp.pos.y > poke!.1 { poke = (i, sp.pos.y) }
        }
        if let (i, _) = poke {
            pokes["s\(i)"] = t
            click()
        }
    }

    private func click() {
        AudioServicesPlaySystemSound(1104)
    }

    private func save() {
        let enc = found.mapValues { Array($0).sorted() }
        if let data = try? JSONEncoder().encode(enc) {
            UserDefaults.standard.set(data, forKey: foundKey)
        }
    }
}

// MARK: - 그리기

enum SeekRender {
    static func draw(_ base: GraphicsContext, _ s: SeekScene, _ st: SeekSnapshot,
                     origin: CGPoint, zoom: CGFloat, view: CGSize, t: Double, effects: Bool = true) {
        var ctx = base
        ctx.scaleBy(x: zoom, y: zoom)
        ctx.translateBy(x: -origin.x, y: -origin.y)
        let vis = CGRect(x: origin.x, y: origin.y, width: view.width / zoom, height: view.height / zoom)
        let cull = vis.insetBy(dx: -90, dy: -130)
        let ww = s.size.width

        s.background(ctx, t, vis)

        for layer in s.order {
            switch layer {
            case .sprite(let i):
                let sp = s.sprites[i]
                guard sp.area(worldWidth: ww).intersects(cull) else { continue }
                drawSprite(ctx, sp, t, poke: st.pokes["s\(i)"], ww: ww)
            case .hide(let i):
                let h = s.hideouts[i]
                guard h.box.insetBy(dx: -60, dy: -80).intersects(cull) else { continue }
                var c = ctx.moved(h.pos.x, h.pos.y)
                if let pk = st.pokes["h:" + h.id] {
                    let d = t - pk
                    if d < 0.4 {
                        c.translateBy(x: CGFloat(sin(d * 45) * 3 * (1 - d / 0.4)), y: 0)
                    }
                }
                if st.open.contains(h.id) {
                    h.art.back?(c, t)
                    for (ti, tg) in s.targets.enumerated() where tg.inside == h.id {
                        let (_, sc, _) = s.targetPlace(ti, t)
                        let oc = c.moved(h.art.occ.x, h.art.occ.y, scale: sc)
                        tg.sprite.fig.art(oc, t + tg.sprite.phase * 10)
                    }
                    if let d = h.decoy {
                        d.art(c.moved(h.art.occ.x, h.art.occ.y, scale: h.occScale), t)
                    }
                    h.art.front(c, t)
                } else {
                    h.art.closed(c, t)
                }
            case .target(let i):
                let tg = s.targets[i]
                guard tg.sprite.area(worldWidth: ww).intersects(cull) else { continue }
                drawSprite(ctx, tg.sprite, t, poke: nil, ww: ww)
            }
        }

        s.overlay?(ctx, t, vis)

        guard effects else { return }
        // 찾은 것: 빨간 크레용 동그라미
        for (i, tg) in s.targets.enumerated() where st.found.contains(tg.id) {
            if let hid = tg.inside, !st.open.contains(hid) { continue }
            let b = s.targetBox(i, t)
            guard b.intersects(cull) else { continue }
            let rx = b.width / 2 + 12
            let ry = b.height / 2 + 12
            let lw = max(4, 3 / zoom)
            ctx.ink(Sh.oval(b.midX, b.midY, rx, ry), lw, Pal.red.opacity(0.85))
            ctx.ink(Sh.oval(b.midX + 2, b.midY - 2, rx + 3, ry - 2), lw * 0.45, Pal.red.opacity(0.5))
            if let ft = st.finds[tg.id] {
                let d = t - ft
                if d < 1.2 {
                    sparkle(ctx, center: pt(b.midX, b.midY), base: max(rx, ry), k: d / 1.2)
                }
            }
        }
        // 힌트: 주황 점선 동그라미
        if let h = st.hint, let i = s.targets.firstIndex(where: { $0.id == h.id }) {
            let d = t - h.time
            if d < 5 {
                let b = s.targetBox(i, t)
                let r = 240 + 16 * CGFloat(sin(d * 4))
                let a = d > 4 ? 5 - d : 1
                ctx.stroke(Sh.circle(b.midX, b.midY, r), with: .color(Pal.orange.opacity(a)),
                           style: StrokeStyle(lineWidth: max(7, 5 / zoom), lineCap: .round, dash: [26, 18]))
            }
        }
    }

    static func drawSprite(_ ctx: GraphicsContext, _ sp: Sprite, _ t: Double, poke: Double?, ww: CGFloat) {
        let at = t + sp.phase * 10
        var (p, f) = sp.place(at, worldWidth: ww)
        if let pk = poke {
            let d = t - pk
            if d < 0.45 { p.y -= CGFloat(sin(d / 0.45 * .pi)) * 18 }
        }
        sp.fig.art(ctx.moved(p.x, p.y, scale: sp.scale, flip: f), at)
    }

    private static func sparkle(_ ctx: GraphicsContext, center c: CGPoint, base: CGFloat, k: Double) {
        let kk = CGFloat(k)
        let a = 1 - k
        for i in 0..<10 {
            let ang = Double(i) / 10 * 2 * Double.pi + 0.3
            let r0 = base + 10 + 40 * kk
            let r1 = r0 + 18
            let ca = CGFloat(cos(ang))
            let sa = CGFloat(sin(ang))
            ctx.ink(Sh.seg(c.x + ca * r0, c.y + sa * r0, c.x + ca * r1, c.y + sa * r1), 4,
                    (i % 2 == 0 ? Pal.yellow : Pal.orange).opacity(a))
        }
        ctx.fill(Sh.star(c.x, c.y - base - 30 - 30 * kk, 14, 6), with: .color(Pal.yellow.opacity(a)))
    }
}
