import SwiftUI

// 숨은그림 찾기 장소들. 모두 3000 × 2000 크기의 큰 그림이에요.
// 새 장소를 만들려면 아래처럼 SceneBuilder로 목표물 → 숨는 곳 → 꾸밈 순서로 놓고 `all`에 추가해요.

enum SeekScenes {
    /// 쉬운 단계 → 조금 더 찾아보기 순. 새 장소는 `SeekScenesExtra`에 두고 여기에만 끼워 넣어요.
    static let all: [SeekScene] = [
        SeekScenesExtra.beach(),
        SeekScenesExtra.farm(),
        camp(),
        SeekScenesExtra.fair(),
        town(),
        winter(),
        jungleGate(),
        jungle(),
        treetop(),
        SeekScenesExtra.space(),
    ]

    // MARK: - 공통 도우미

    static func crowdPerson(_ r: inout SeededRNG, _ p: CGPoint, winter: Bool = false) -> Sprite {
        let kid = r.chance(0.35)
        var l = Looks.random(&r, kid: kid, winter: winter)
        if kid && r.chance(0.15) { l.held = .balloon(r.pick(Pal.calm)) }
        let walking = r.chance(0.45)
        let pose: Pose = walking ? .walk : (r.chance(0.1) ? .wave : .stand)
        let motion: Motion = walking ? .walk(range: r.r(40, 140), speed: r.r(16, 30)) : .none
        return Sprite(fig: Draw.person(l, pose), pos: p, scale: kid ? 0.78 : 1, flip: r.chance(0.5),
                      motion: motion, phase: r.unit(), pokable: true)
    }

    static func clouds(_ ctx: GraphicsContext, _ t: Double, _ W: CGFloat, _ list: [(CGFloat, CGFloat, CGFloat)]) {
        let span = W + 500
        for (i, c) in list.enumerated() {
            let speed = 8 + CGFloat(i % 3) * 3
            var x = (c.0 + CGFloat(t) * speed).truncatingRemainder(dividingBy: span)
            x -= 250
            let s = c.2
            let y = c.1
            ctx.merged([Sh.circle(x - 40 * s, y, 28 * s), Sh.circle(x, y - 14 * s, 36 * s), Sh.circle(x + 42 * s, y, 26 * s),
                        Sh.rect(x - 62 * s, y - 4 * s, 124 * s, 28 * s, 14 * s)], .white, 2)
        }
    }

    static func tuft(_ ctx: GraphicsContext, _ p: CGPoint, _ c: Color) {
        ctx.ink(Sh.poly([pt(p.x - 6, p.y), pt(p.x - 3, p.y - 8), pt(p.x, p.y), pt(p.x + 3, p.y - 9), pt(p.x + 6, p.y)], close: false), 1.6, c)
    }

    static func randomTree(_ r: inout SeededRNG, _ p: CGPoint) -> Sprite {
        if r.chance(0.55) {
            let fruit: Color? = r.chance(0.2) ? Pal.red : nil
            return Sprite(fig: Draw.tree(r.r(48, 76), r.pick([Pal.leaf, Pal.leafDark, Pal.leafLight]), fruit: fruit), pos: p)
        }
        return Sprite(fig: Draw.pine(r.r(120, 175), r.pick([Pal.pineGreen, Pal.leafDark])), pos: p)
    }

    // MARK: - 1. 숲속 캠핑장

    static func camp() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 11, size: CGSize(width: W, height: H))
        let lake = pt(2200, 1450)
        let lrx: CGFloat = 560
        let lry: CGFloat = 290
        func inLake(_ p: CGPoint, _ m: CGFloat = 0) -> Bool {
            let dx = (p.x - lake.x) / (lrx + m)
            let dy = (p.y - lake.y) / (lry + m)
            return dx * dx + dy * dy < 1
        }
        var road = Path()
        road.move(to: pt(-60, 980))
        road.addCurve(to: pt(1500, 1060), control1: pt(600, 860), control2: pt(1000, 1180))
        road.addCurve(to: pt(3060, 880), control1: pt(1900, 960), control2: pt(2300, 1000))
        var roadPts: [CGPoint] = []
        for i in 0...40 {
            let k = CGFloat(i) / 40
            func bez(_ a: CGPoint, _ b1: CGPoint, _ c: CGPoint, _ d: CGPoint, _ u: CGFloat) -> CGPoint {
                let v = 1 - u
                let x = v * v * v * a.x + 3 * v * v * u * b1.x + 3 * v * u * u * c.x + u * u * u * d.x
                let y = v * v * v * a.y + 3 * v * v * u * b1.y + 3 * v * u * u * c.y + u * u * u * d.y
                return pt(x, y)
            }
            roadPts.append(bez(pt(-60, 980), pt(600, 860), pt(1000, 1180), pt(1500, 1060), k))
            roadPts.append(bez(pt(1500, 1060), pt(1900, 960), pt(2300, 1000), pt(3060, 880), k))
        }
        func onRoad(_ p: CGPoint, _ m: CGFloat = 60) -> Bool {
            roadPts.contains { hypot($0.x - p.x, $0.y - p.y) < m }
        }
        func land(_ p: CGPoint) -> Bool { p.y > 460 && !inLake(p, 40) }

        // 목표물
        b.target("taeri", "태리", "꽃밭에서 손을 흔들고 있어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(470, 1640), scale: 0.8))
        b.hide("bush1", .bush(120, Pal.leaf), at: pt(760, 1200))
        b.target("crowncat", "왕관 쓴 고양이", "빨간 열매 덤불을 톡톡 눌러 봐요",
                 Sprite(fig: Draw.cat(Pal.c("#f2a65a"), crown: true), pos: .zero), inside: "bush1")
        b.hide("bush2", .bush(110, Pal.leafDark), at: pt(2650, 720))
        b.target("rabbit", "하얀 토끼", "숲 가장자리 열매 덤불 속에 있어요",
                 Sprite(fig: Draw.rabbit(.white), pos: .zero), inside: "bush2")
        b.hide("tent1", .tent(Pal.c("#f08a5d")), at: pt(1480, 770), occScale: 0.8)
        b.target("sleeper", "잠꾸러기", "텐트 안에서 쿨쿨 자고 있어요",
                 Sprite(fig: Draw.sleeper(Pal.c("#6a7bd1")), pos: .zero), inside: "tent1")
        b.target("bear", "낚시하는 곰", "호수에서 물고기를 낚고 있어요",
                 Sprite(fig: Draw.fishingBear(), pos: pt(1570, 1430)))
        b.target("duckling", "노란 아기 오리", "하얀 오리들 사이에서 헤엄쳐요",
                 Sprite(fig: Draw.duck(Pal.yellow), pos: pt(2350, 1560), scale: 0.75, motion: .walk(range: 50, speed: 10)))
        b.add(Sprite(fig: Draw.tree(70, Pal.leaf), pos: pt(260, 700)))
        b.target("bluebird", "파란 새", "나무 꼭대기에 앉아 있어요",
                 Sprite(fig: Draw.bird(Pal.blue, flying: false), pos: pt(260, 701), scale: 1.2, lift: 158))
        b.add(Sprite(fig: Draw.lilypad(), pos: pt(2560, 1329)))
        b.target("frog", "개구리", "연잎 위에 앉아 있어요",
                 Sprite(fig: Draw.frog(), pos: pt(2560, 1330), lift: 3))
        b.target("balloonkid", "빨간 풍선 든 아이", "흙길을 따라 걷고 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#5b8def"); $0.hairStyle = .spiky; $0.held = .balloon(Pal.red); $0.cheeks = true
                 }, .walk), pos: pt(1900, 990), scale: 0.78, motion: .walk(range: 140, speed: 20)))
        b.target("mushroom", "빨간 버섯", "큰 나무들 아래를 살펴봐요",
                 Sprite(fig: Draw.mushroom(Pal.red, dots: true), pos: pt(170, 1880), scale: 1.2))
        b.target("scarfdog", "초록 목도리 강아지", "목도리 없는 강아지들 사이를 봐요",
                 Sprite(fig: Draw.dog(Pal.c("#e0c9a6"), ear: Pal.c("#a0704a"), scarf: Pal.c("#4cb07a")),
                        pos: pt(1100, 1760), motion: .walk(range: 70, speed: 18)))
        b.target("yellowcap", "노란 모자 탐험가", "호수 오른쪽 흙길을 걷고 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#8d5f3c"); $0.hat = .cap(Pal.yellow); $0.bottom = Pal.c("#3d5a80"); $0.skin = Pal.skins[1]
                 }, .walk), pos: pt(2480, 1040), motion: .walk(range: 80, speed: 16)))
        b.add(Sprite(fig: Draw.log(84), pos: pt(500, 1320)))
        b.target("logcat", "통나무 위 고양이", "쓰러진 통나무 위를 봐요",
                 Sprite(fig: Draw.cat(.white), pos: pt(500, 1321), lift: 20))
        b.hide("bush-snail", .bush(108, Pal.leafDark), at: pt(1620, 1860))
        b.target("snail", "느린 달팽이", "아래쪽 열매 덤불을 눌러 봐요",
                 Sprite(fig: Draw.snail(), pos: .zero), inside: "bush-snail")
        b.hide("box-camp", .box, at: pt(980, 1180))
        b.target("campmouse", "상자 속 생쥐", "모닥불 근처 나무 상자를 열어 봐요",
                 Sprite(fig: Draw.mouse(), pos: .zero), inside: "box-camp")
        b.target("owl", "밤부엉이", "왼쪽 큰 나무 높은 가지를 봐요",
                 Sprite(fig: Draw.bird(Pal.c("#8a6a52"), flying: false), pos: pt(260, 702), scale: 1.15, lift: 210))
        b.target("purpleflag", "보라 깃발 아이", "꽃밭 오른쪽을 천천히 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#4cb07a"); $0.hairStyle = .pigtails; $0.held = .flag(Pal.c("#9b6fd6")); $0.cheeks = true
                 }, .walk), pos: pt(720, 1680), scale: 0.78, motion: .walk(range: 70, speed: 16)))

        // 열어 볼 수 있는 곳 (빈 곳도 있어요)
        b.hide("tent2", .tent(Pal.c("#6a9fd8")), at: pt(1700, 800), decoy: Draw.mouse())
        b.hide("tent3", .tent(Pal.c("#8bc34a")), at: pt(1290, 830))
        b.hide("tent4", .tent(Pal.c("#e0b84a")), at: pt(1910, 760), decoy: Draw.snail())
        b.hide("bush3", .bush(100, Pal.leaf), at: pt(420, 1060), decoy: Draw.mouse())
        b.hide("bush4", .bush(100, Pal.leafLight), at: pt(1950, 1760), decoy: Draw.bird(Pal.c("#a0704a"), flying: false))
        b.hide("bush5", .bush(110, Pal.leafDark), at: pt(2880, 1220))
        b.hide("bush6", .bush(95, Pal.leaf), at: pt(1250, 1560), decoy: Draw.snail())
        b.hide("bush7", .bush(100, Pal.leafLight), at: pt(900, 1820), decoy: Draw.mouse())

        // 모닥불
        let fire = pt(1100, 1320)
        b.add(Sprite(fig: Draw.campfire(), pos: fire, scale: 1.3))
        b.add(Sprite(fig: Draw.log(70), pos: pt(fire.x - 80, fire.y - 10)))
        b.add(Sprite(fig: Draw.log(70), pos: pt(fire.x + 82, fire.y - 6)))
        b.add(Sprite(fig: Draw.person(Looks.random(&b.rng, kid: false), .sit), pos: pt(fire.x - 80, fire.y - 9), pokable: true))
        b.add(Sprite(fig: Draw.person(Looks.random(&b.rng, kid: true), .sit), pos: pt(fire.x + 84, fire.y - 5), scale: 0.78, pokable: true))
        b.add(Sprite(fig: Draw.person(Looks.random(&b.rng, kid: false), .stand), pos: pt(fire.x + 10, fire.y + 50), pokable: true))

        // 나무·풀숲
        b.scatter(50, in: CGRect(x: 0, y: 470, width: W, height: 170), gap: -14, where: land) { r, p in randomTree(&r, p) }
        b.scatter(30, in: CGRect(x: 0, y: 650, width: W, height: 1350), gap: 24, where: { land($0) && !onRoad($0, 90) }) { r, p in randomTree(&r, p) }
        b.scatter(10, in: CGRect(x: 0, y: 1680, width: 540, height: 320), gap: 0, where: land) { r, p in randomTree(&r, p) }
        b.scatter(26, in: CGRect(x: 0, y: 600, width: W, height: 1400), gap: 10, where: { land($0) && !onRoad($0) }) { r, p in
            Sprite(fig: Draw.bush(r.r(60, 95), r.pick([Pal.leaf, Pal.leafDark, Pal.leafLight])), pos: p)
        }
        b.scatter(14, in: CGRect(x: 0, y: 600, width: W, height: 1400), gap: 10, where: land) { r, p in
            Sprite(fig: Draw.rock(r.r(30, 60)), pos: p)
        }
        b.scatter(22, in: CGRect(x: 260, y: 1500, width: 520, height: 320), gap: 0, where: land) { r, p in
            Sprite(fig: Draw.flowers([r.pick([Pal.pink, Pal.c("#ffffff"), Pal.c("#b39ddb")]), Pal.pink, Pal.c("#ff8a65")]), pos: p)
        }
        b.scatter(40, in: CGRect(x: 0, y: 600, width: W, height: 1400), gap: 0, where: { land($0) && !onRoad($0, 50) }) { r, p in
            Sprite(fig: Draw.flowers([r.pick([Pal.pink, Pal.c("#ffffff"), Pal.c("#b39ddb"), Pal.c("#90caf9")])]), pos: p)
        }
        b.scatter(8, in: CGRect(x: 0, y: 700, width: W, height: 1300), gap: 4, where: land) { r, p in
            Sprite(fig: Draw.mushroom(Pal.c("#b5835a"), dots: false), pos: p, scale: r.r(0.8, 1.1))
        }
        b.scatter(4, in: CGRect(x: 0, y: 700, width: W, height: 1300), gap: 10, where: { land($0) && !onRoad($0) }) { r, p in
            Sprite(fig: Draw.log(r.r(60, 90)), pos: p)
        }

        // 호수
        b.scatter(12, in: CGRect(x: lake.x - lrx, y: lake.y - lry, width: lrx * 2, height: lry * 2), gap: 4,
                  where: { inLake($0, -60) }) { _, p in Sprite(fig: Draw.lilypad(), pos: p) }
        b.scatter(9, in: CGRect(x: lake.x - lrx, y: lake.y - lry, width: lrx * 2, height: lry * 2), gap: 4,
                  where: { inLake($0, -130) }) { r, p in
            Sprite(fig: Draw.duck(.white), pos: p, motion: .walk(range: r.r(30, 70), speed: r.r(8, 14)), phase: r.unit(), pokable: true)
        }
        b.add(Sprite(fig: Draw.boat(.white), pos: pt(2150, 1380), motion: .walk(range: 120, speed: 10), phase: 0.3))

        // 동물
        b.scatter(7, in: CGRect(x: 0, y: 650, width: W, height: 1350), gap: 6, where: land) { r, p in
            Sprite(fig: Draw.rabbit(r.pick([Pal.c("#b08968"), Pal.c("#9e9e9e"), Pal.c("#d7b899")])), pos: p,
                   flip: r.chance(0.5), motion: .hop, phase: r.unit(), pokable: true)
        }
        b.scatter(3, in: CGRect(x: 0, y: 650, width: W, height: 1350), gap: 6, where: land) { r, p in
            Sprite(fig: Draw.cat(r.pick([Pal.c("#9e9e9e"), Pal.c("#4a4a4a"), Pal.c("#f5f5f5")])), pos: p, flip: r.chance(0.5), pokable: true)
        }
        b.scatter(3, in: CGRect(x: 0, y: 650, width: W, height: 1350), gap: 6, where: land) { r, p in
            Sprite(fig: Draw.dog(Pal.c("#e0c9a6"), ear: Pal.c("#a0704a")), pos: p,
                   motion: .walk(range: r.r(60, 120), speed: 26), phase: r.unit(), pokable: true)
        }
        b.scatter(6, in: CGRect(x: 0, y: 480, width: W, height: 500), gap: 0) { r, p in
            Sprite(fig: Draw.bird(r.pick([Pal.c("#a0704a"), Pal.c("#8a8a8a")]), flying: true), pos: p,
                   motion: .fly(range: r.r(150, 300), speed: r.r(50, 80)), phase: r.unit())
        }

        // 캠핑 온 사람들
        b.scatter(48, in: CGRect(x: 0, y: 640, width: W, height: 1360), gap: 6, where: land) { r, p in crowdPerson(&r, p) }

        var tufts: [CGPoint] = []
        for _ in 0..<320 {
            let p = pt(b.rng.r(0, W), b.rng.r(470, H))
            if !inLake(p, 20) { tufts.append(p) }
        }
        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(200, 120, 1.2), (900, 200, 0.9), (1600, 110, 1.4), (2300, 230, 1.0), (2900, 150, 0.8)]

        return b.build(id: "camp", title: "숲속 캠핑장", blurb: "텐트·호수·덤불을 열어 보세요", difficulty: 1, start: pt(1300, 1150), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 500)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#bfe0f5"), Pal.c("#eef8fb")]), startPoint: .zero, endPoint: pt(0, 500)))
            ctx.blob(Sh.circle(2700, 140, 60), Pal.yellow, 3)
            clouds(ctx, t, W, cloudList)
            ctx.merged([Sh.oval(500, 470, 700, 140), Sh.oval(1500, 480, 650, 110), Sh.oval(2500, 470, 760, 150)], Pal.c("#d7ecbc"))
            ctx.fill(Path(CGRect(x: 0, y: 470, width: W, height: H - 470)), with: .color(Pal.grass))
            ctx.ink(Sh.seg(0, 470, W, 470), 2.4)
            ctx.stroke(road, with: .color(.seekInk), style: StrokeStyle(lineWidth: 88, lineCap: .round))
            ctx.stroke(road, with: .color(Pal.dirt), style: StrokeStyle(lineWidth: 80, lineCap: .round))
            ctx.blob(Sh.oval(lake.x, lake.y, lrx, lry), Pal.water, 3)
            ctx.ink(Sh.oval(lake.x, lake.y + 6, lrx - 30, lry - 20), 2, Pal.waterDark.opacity(0.5))
            for i in 0..<16 {
                let a = Double(i) * 0.9
                let x = lake.x + CGFloat(cos(a * 1.3)) * lrx * 0.62
                let y = lake.y + CGFloat(sin(a * 2.1)) * lry * 0.62
                let s = CGFloat(sin(t * 1.5 + a)) * 10
                ctx.ink(Sh.seg(x - 18 + s, y, x + 18 + s, y), 2, Pal.waterDark)
            }
            let tv = vis.insetBy(dx: -20, dy: -20)
            for p in tufts where tv.contains(p) { tuft(ctx, p, Pal.grassDark) }
        })
    }

    // MARK: - 2. 북적북적 시장 마을

    static func town() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 23, size: CGSize(width: W, height: H))
        let houseY: CGFloat = 640
        let fountainAt = pt(1500, 1220)

        // 집들 (문 몇 개는 열 수 있어요)
        let styles: [Draw.HouseStyle] = [
            .init(wall: Pal.c("#f6d8b8"), roof: Pal.c("#c0564a"), door: Pal.c("#8d5f3c")),
            .init(wall: Pal.c("#cfe3f2"), roof: Pal.c("#4a7bb0"), door: Pal.c("#e8453c")),
            .init(wall: Pal.c("#f3c6c6"), roof: Pal.c("#8a5a9e"), door: Pal.c("#4a7bb0")),
            .init(wall: Pal.c("#d8ecc6"), roof: Pal.c("#6b8e4e"), door: Pal.c("#c08a5a")),
            .init(wall: Pal.c("#efe2a8"), roof: Pal.c("#c0564a"), door: Pal.c("#6b8e4e")),
        ]
        var doors: [(CGPoint, Color)] = []
        var x: CGFloat = 70
        var hi = 0
        while x < W - 200 {
            let w = b.rng.r(200, 245)
            let h = b.rng.r(150, 185)
            let st = styles[hi % styles.count]
            b.add(Sprite(fig: Draw.house(w, h, st), pos: pt(x + w / 2, houseY)))
            doors.append((pt(x + w / 2, houseY + 0.5), st.door))
            x += w + 34
            hi += 1
        }

        // 목표물
        b.target("taeri", "태리", "분수 왼쪽 사람들 사이에 있어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(1050, 1310), scale: 0.8))
        b.target("icecream", "아이스크림 든 아저씨", "오른쪽 길을 걷고 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#5aa6a0"); $0.hairStyle = .bald; $0.hair = Pal.hairs[1]; $0.held = .iceCream; $0.skin = Pal.skins[2]
                 }, .walk), pos: pt(2650, 1190), motion: .walk(range: 110, speed: 18)))
        b.target("grandma", "노란 우산 할머니", "왼쪽 시장 앞을 천천히 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#9b6fd6"); $0.dress = true; $0.hairStyle = .bun; $0.hair = Pal.c("#cfcfcf"); $0.held = .umbrella(Pal.yellow)
                 }, .walk), pos: pt(820, 1140), motion: .walk(range: 90, speed: 12)))
        b.hide("door-dog", .door(doors[6].1), at: doors[6].0)
        b.target("dog", "문 뒤 강아지", "집 문을 하나씩 열어 봐요",
                 Sprite(fig: Draw.dog(Pal.c("#f0d9b5"), ear: Pal.c("#8d5f3c"), scarf: Pal.red), pos: .zero), inside: "door-dog")
        b.target("chef", "요리사", "시장 가게 앞에 서 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = .white; $0.bottom = Pal.c("#5a4a42"); $0.hat = .chef; $0.skin = Pal.skins[1]
                 }), pos: pt(1800, 952)))
        b.target("redcar", "빨간 자동차", "아랫길을 달리고 있어요",
                 Sprite(fig: Draw.car(Pal.red), pos: pt(500, 1650), motion: .loop(speed: 55)))
        b.target("yellowbird", "분수대 위 노란 새", "분수 꼭대기를 봐요",
                 Sprite(fig: Draw.bird(Pal.yellow, flying: false), pos: pt(fountainAt.x, fountainAt.y + 1), scale: 1.1, lift: 84))
        b.hide("box-cat", .box, at: pt(2460, 990))
        b.target("boxcat", "상자 속 고양이", "시장 옆 상자를 열어 봐요",
                 Sprite(fig: Draw.cat(Pal.c("#8a8a8a")), pos: .zero), inside: "box-cat")
        b.target("flagkid", "깃발 든 아이", "왼쪽 끝을 살펴봐요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#f39a3d"); $0.hairStyle = .short; $0.held = .flag(Pal.c("#4cb07a")); $0.cheeks = true
                 }), pos: pt(300, 1330), scale: 0.78))
        b.add(Sprite(fig: Draw.bench(), pos: pt(2050, 1430)))
        b.target("reader", "책 읽는 아이", "의자에 앉아 책을 읽어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#e86f8a"); $0.hairStyle = .long; $0.hair = Pal.hairs[2]; $0.held = .book; $0.cheeks = true
                 }, .sit), pos: pt(2050, 1431), scale: 0.85))
        b.target("redballoon", "빨간 풍선", "왼쪽 벤치 근처를 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#6a7bd1"); $0.hairStyle = .short; $0.held = .balloon(Pal.red); $0.cheeks = true
                 }, .walk), pos: pt(700, 1280), scale: 0.8, motion: .walk(range: 90, speed: 18)))
        b.target("pinkumb", "분홍 우산", "분수 아래쪽을 천천히 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#5b8def"); $0.dress = true; $0.hairStyle = .long; $0.hair = Pal.hairs[3]; $0.held = .umbrella(Pal.pink)
                 }, .walk), pos: pt(1320, 1480), motion: .walk(range: 80, speed: 14)))
        b.target("benchcat", "의자 위 하얀 고양이", "왼쪽에서 두 번째 의자를 봐요",
                 Sprite(fig: Draw.cat(.white), pos: pt(950, 1431), lift: 34))
        b.hide("box-mouse", .box, at: pt(2100, 1180))
        b.target("boxmouse", "상자 속 생쥐", "가게 앞 나무 상자를 열어 봐요",
                 Sprite(fig: Draw.mouse(), pos: .zero), inside: "box-mouse")
        b.target("chefhat", "높은 모자 요리사", "분수 오른쪽 가게 앞이에요",
                 Sprite(fig: Draw.person(look {
                     $0.top = .white; $0.bottom = Pal.c("#3d5a80"); $0.hat = .chef; $0.held = .book; $0.skin = Pal.skins[2]
                 }), pos: pt(1980, 1100)))
        b.hide("door-rabbit", .door(doors[2].1), at: doors[2].0)
        b.target("doorrabbit", "문 뒤 토끼", "분홍빛 집 문을 열어 봐요",
                 Sprite(fig: Draw.rabbit(Pal.c("#f4c4d4")), pos: .zero), inside: "door-rabbit")
        b.target("bluescooter", "파란 자동차", "윗길을 천천히 달려요",
                 Sprite(fig: Draw.car(Pal.blue), pos: pt(800, 1760), motion: .loop(speed: -42)))

        // 열어 볼 수 있는 곳
        b.hide("door1", .door(doors[1].1), at: doors[1].0, decoy: Draw.cat(Pal.c("#4a4a4a")))
        b.hide("door3", .door(doors[3].1), at: doors[3].0, occScale: 0.72,
               decoy: Draw.person(look { $0.top = Pal.c("#6b705c"); $0.hairStyle = .bald; $0.hair = Pal.c("#cfcfcf"); $0.beard = false }, .wave))
        b.hide("door8", .door(doors[8].1), at: doors[8].0)
        b.hide("door9", .door(doors[min(9, doors.count - 1)].1), at: doors[min(9, doors.count - 1)].0, decoy: Draw.mouse())
        b.hide("box1", .box, at: pt(560, 990), decoy: Draw.mouse())
        b.hide("box2", .box, at: pt(1500, 980))

        // 거리 꾸밈
        var lx: CGFloat = 200
        while lx < W {
            b.add(Sprite(fig: Draw.lamp(), pos: pt(lx, 700)))
            lx += 330
        }
        let stallColors: [Color] = [Pal.red, Pal.c("#4a90d9"), Pal.c("#4cb07a"), Pal.orange, Pal.c("#9b6fd6"), Pal.c("#e86f8a")]
        let goods: [[Color]] = [[Pal.red, Pal.c("#8bc34a")], [Pal.orange, Pal.yellow], [Pal.c("#7cc46a"), Pal.red],
                                [Pal.c("#d98c5f"), Pal.cream], [Pal.c("#9b6fd6"), Pal.c("#e86f8a")], [Pal.yellow, Pal.orange]]
        for (i, sx) in ([320, 760, 1200, 1800, 2240, 2680] as [CGFloat]).enumerated() {
            b.add(Sprite(fig: Draw.stall(stallColors[i], goods: goods[i]), pos: pt(sx, 920)))
        }
        b.add(Sprite(fig: Draw.fountain(), pos: fountainAt))
        for bx in [450, 950, 2550] as [CGFloat] {
            b.add(Sprite(fig: Draw.bench(), pos: pt(bx, 1430)))
        }
        b.scatter(16, in: CGRect(x: 0, y: 1840, width: W, height: 150), gap: 10) { r, p in
            Sprite(fig: Draw.tree(r.r(45, 65), r.pick([Pal.leaf, Pal.leafDark]), fruit: r.chance(0.3) ? Pal.red : nil), pos: p)
        }
        b.scatter(24, in: CGRect(x: 0, y: 1820, width: W, height: 170), gap: 0) { r, p in
            Sprite(fig: Draw.flowers([r.pick([Pal.pink, Pal.c("#ffffff"), Pal.c("#b39ddb"), Pal.c("#90caf9")])]), pos: p)
        }

        // 자동차 (빨간 차는 하나뿐)
        for (cx, col) in [(1250, "#4a90d9"), (2000, "#7cc46a"), (2750, "#f5f5f5")] as [(CGFloat, String)] {
            b.add(Sprite(fig: Draw.car(Pal.c(col)), pos: pt(cx, 1650), motion: .loop(speed: 55)))
        }
        for (cx, col) in [(200, "#f39a3d"), (1000, "#3fb6c6"), (1800, "#9b6fd6"), (2600, "#8a96a3")] as [(CGFloat, String)] {
            b.add(Sprite(fig: Draw.car(Pal.c(col)), pos: pt(cx, 1760), motion: .loop(speed: -50)))
        }

        // 비둘기
        b.scatter(12, in: CGRect(x: 1300, y: 1250, width: 400, height: 150), gap: 0) { r, p in
            Sprite(fig: Draw.bird(Pal.c("#9aa3ad"), flying: false), pos: p, flip: r.chance(0.5),
                   motion: r.chance(0.5) ? .hop : .bob, phase: r.unit(), pokable: true)
        }
        // 사람들
        let plaza = CGRect(x: 60, y: 700, width: W - 120, height: 820)
        func walkable(_ p: CGPoint) -> Bool { hypot(p.x - fountainAt.x, (p.y - fountainAt.y) * 1.5) > 150 }
        b.scatter(5, in: plaza, gap: 6, where: walkable) { r, p in
            Sprite(fig: Draw.dog(r.pick([Pal.c("#e0c9a6"), Pal.c("#6d4c41"), Pal.c("#f5f5f5")]), ear: Pal.c("#5d4037")), pos: p,
                   motion: .walk(range: r.r(50, 110), speed: 24), phase: r.unit(), pokable: true)
        }
        b.scatter(2, in: plaza, gap: 6, where: walkable) { r, p in
            Sprite(fig: Draw.cat(r.pick([Pal.c("#f5f5f5"), Pal.c("#4a4a4a")])), pos: p, flip: r.chance(0.5), pokable: true)
        }
        b.scatter(72, in: plaza, gap: 4, where: walkable) { r, p in crowdPerson(&r, p) }

        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(300, 110, 1.1), (1100, 170, 0.9), (1900, 90, 1.3), (2600, 180, 1.0)]
        var skyline: [CGRect] = []
        var sx: CGFloat = 0
        while sx < W {
            let w = b.rng.r(90, 180)
            let h = b.rng.r(120, 260)
            skyline.append(CGRect(x: sx, y: 470 - h, width: w, height: h + 10))
            sx += w + b.rng.r(0, 30)
        }
        var tufts: [CGPoint] = []
        for _ in 0..<70 { tufts.append(pt(b.rng.r(0, W), b.rng.r(1820, H))) }

        return b.build(id: "town", title: "북적북적 시장 마을", blurb: "문과 상자 속 친구를 찾아요", difficulty: 2, start: fountainAt, background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 480)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#bfe0f5"), Pal.c("#eef8fb")]), startPoint: .zero, endPoint: pt(0, 480)))
            clouds(ctx, t, W, cloudList)
            for r in skyline {
                ctx.fill(Path(r), with: .color(Pal.c("#dde6ee")))
                ctx.stroke(Path(r), with: .color(Pal.c("#b9c6d2")), lineWidth: 2)
            }
            // 광장
            ctx.fill(Path(CGRect(x: 0, y: 470, width: W, height: 1080)), with: .color(Pal.c("#efe5d2")))
            ctx.ink(Sh.seg(0, 470, W, 470), 2.4)
            var grid = Path()
            var gx: CGFloat = 0
            while gx <= W { grid.move(to: pt(gx, 700)); grid.addLine(to: pt(gx, 1540)); gx += 90 }
            var gy: CGFloat = 700
            while gy <= 1540 { grid.move(to: pt(0, gy)); grid.addLine(to: pt(W, gy)); gy += 90 }
            ctx.stroke(grid, with: .color(Pal.c("#e2d5bd")), lineWidth: 2)
            // 찻길
            ctx.fill(Path(CGRect(x: 0, y: 1550, width: W, height: 260)), with: .color(Pal.c("#9a958f")))
            ctx.fill(Path(CGRect(x: 0, y: 1540, width: W, height: 14)), with: .color(Pal.c("#d6d0c6")))
            ctx.ink(Sh.seg(0, 1540, W, 1540), 2.4)
            ctx.ink(Sh.seg(0, 1554, W, 1554), 2)
            ctx.ink(Sh.seg(0, 1810, W, 1810), 2.4)
            ctx.stroke(Sh.seg(0, 1690, W, 1690), with: .color(.white), style: StrokeStyle(lineWidth: 6, dash: [50, 40]))
            for i in 0..<6 {
                ctx.fill(Path(CGRect(x: 1420 + CGFloat(i) * 30, y: 1560, width: 16, height: 240)), with: .color(Color.white.opacity(0.85)))
            }
            // 아래 풀밭
            ctx.fill(Path(CGRect(x: 0, y: 1811, width: W, height: H - 1811)), with: .color(Pal.grass))
            let tv = vis.insetBy(dx: -20, dy: -20)
            for p in tufts where tv.contains(p) { tuft(ctx, p, Pal.grassDark) }
        })
    }

    // MARK: - 3. 눈 오는 겨울 마을

    static func winter() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 37, size: CGSize(width: W, height: H))
        let pond = pt(1650, 1330)
        let prx: CGFloat = 600
        let pry: CGFloat = 260
        func inPond(_ p: CGPoint, _ m: CGFloat = 0) -> Bool {
            let dx = (p.x - pond.x) / (prx + m)
            let dy = (p.y - pond.y) / (pry + m * 0.4)
            return dx * dx + dy * dy < 1
        }
        func land(_ p: CGPoint) -> Bool { p.y > 470 && !inPond(p, 50) }

        // 오두막
        var doors: [(CGPoint, Color)] = []
        for i in 0..<7 {
            let cx = 230 + CGFloat(i) * 420
            b.add(Sprite(fig: Draw.cabin(220, 140), pos: pt(cx, 660)))
            doors.append((pt(cx, 660.5), Pal.c("#8d5f3c")))
        }
        b.add(Sprite(fig: Draw.xmasTree(), pos: pt(1500, 1000)))

        // 목표물
        b.target("taeri", "태리", "얼음 호수 왼쪽 아래에 있어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(760, 1500), scale: 0.8))
        b.hide("door-santa", .door(doors[4].1), at: doors[4].0, occScale: 0.72)
        b.target("santa", "산타 할아버지", "오두막 문을 하나씩 열어 봐요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.red; $0.bottom = Pal.red; $0.beard = true; $0.hat = .santa; $0.hair = .white
                 }, .wave), pos: .zero), inside: "door-santa")
        b.target("tophat", "모자 쓴 눈사람", "눈사람들 중에 모자를 쓴 친구",
                 Sprite(fig: Draw.snowman(hat: true, scarf: Pal.c("#4cb07a")), pos: pt(650, 1080)))
        b.target("penguin", "스케이트 타는 펭귄", "얼음 호수 위를 미끄러져요",
                 Sprite(fig: Draw.penguin(scarf: Pal.blue), pos: pt(1700, 1360), scale: 1.1, motion: .walk(range: 220, speed: 28)))
        b.target("rudolph", "코가 빨간 순록", "오른쪽 아래 순록들 사이에 있어요",
                 Sprite(fig: Draw.reindeer(redNose: true), pos: pt(2500, 1720), motion: .walk(range: 60, speed: 10)))
        b.target("sleddog", "썰매 탄 강아지", "왼쪽 아래 썰매장을 봐요",
                 Sprite(fig: Draw.sled(Pal.red, rider: Draw.dog(Pal.c("#c98d5a"), ear: Pal.c("#6d4c41"), scarf: Pal.yellow), riderScale: 0.9),
                        pos: pt(520, 1860), scale: 1.1))
        b.hide("pile-rabbit", .snowPile(110), at: pt(380, 1320))
        b.target("snowrabbit", "눈 더미 속 토끼", "커다란 눈 더미를 눌러 봐요",
                 Sprite(fig: Draw.rabbit(.white), pos: .zero), inside: "pile-rabbit")
        b.hide("gift-bear", .gift(Pal.c("#4cb07a")), at: pt(1580, 1018))
        b.target("teddy", "선물 상자 속 곰 인형", "크리스마스 트리 아래 선물을 열어 봐요",
                 Sprite(fig: Draw.bear(Pal.c("#c98d5a")), pos: .zero, scale: 0.42), inside: "gift-bear")
        b.hide("igloo", .igloo, at: pt(2700, 1150), occScale: 0.75)
        b.target("polarbear", "이글루 속 북극곰", "얼음집 입구를 눌러 봐요",
                 Sprite(fig: Draw.bear(.white), pos: .zero), inside: "igloo")
        b.target("yellowhat", "노란 모자 아이", "오두막 앞 눈길에 서 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#5b8def"); $0.bottom = Pal.c("#3d5a80"); $0.hat = .beanie(Pal.yellow)
                     $0.scarf = Pal.blue; $0.cheeks = true; $0.hairStyle = .short
                 }, .wave), pos: pt(1100, 980), scale: 0.78))
        b.target("treebird", "트리 위 빨간 새", "크리스마스 트리 위쪽 가지를 봐요",
                 Sprite(fig: Draw.bird(Pal.red, flying: false), pos: pt(1500, 1001), scale: 1.35, lift: 200))
        b.hide("gift-rabbit", .gift(Pal.pink), at: pt(1260, 1045))
        b.target("giftrabbit", "선물 속 토끼", "트리에서 조금 떨어진 분홍 선물을 열어요",
                 Sprite(fig: Draw.rabbit(.white), pos: .zero, scale: 0.42), inside: "gift-rabbit")
        b.target("scarfedcat", "빨간 목도리 고양이", "순록들보다 왼쪽 눈밭이에요",
                 Sprite(fig: Draw.cat(Pal.c("#d7d7d7"), scarf: Pal.red), pos: pt(1980, 1680), flip: true))
        b.hide("gift-penguin", .gift(Pal.yellow), at: pt(1720, 1035))
        b.target("giftpenguin", "선물 속 아기 펭귄", "트리 오른쪽 노란 선물을 열어요",
                 Sprite(fig: Draw.penguin(scarf: Pal.pink), pos: .zero, scale: 0.55), inside: "gift-penguin")
        b.target("iceskater", "분홍 목도리 스케이터", "얼음 호수 왼쪽을 빙글빙글",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.pink; $0.bottom = Pal.c("#3d5a80"); $0.scarf = Pal.pink
                     $0.hat = .beanie(Pal.c("#9b6fd6")); $0.cheeks = true; $0.hairStyle = .long
                 }, .walk), pos: pt(1400, 1280), scale: 0.8, motion: .walk(range: 160, speed: 26)))
        b.target("cabinbird", "오두막 위 파란 새", "왼쪽에서 세 번째 지붕을 봐요",
                 Sprite(fig: Draw.bird(Pal.blue, flying: false), pos: pt(doors[2].0.x, doors[2].0.y), scale: 1.2, lift: 150))

        // 열어 볼 수 있는 곳
        b.hide("door0", .door(doors[0].1), at: doors[0].0, decoy: Draw.cat(Pal.c("#f2a65a"), scarf: Pal.red))
        b.hide("door2", .door(doors[2].1), at: doors[2].0)
        b.hide("door6", .door(doors[6].1), at: doors[6].0, decoy: Draw.mouse())
        b.hide("gift1", .gift(Pal.red), at: pt(1420, 1015))
        b.hide("gift3", .gift(Pal.blue), at: pt(1500, 1032), decoy: Draw.mouse())
        b.hide("pile2", .snowPile(105), at: pt(880, 1700), decoy: Draw.bird(Pal.red, flying: false))
        b.hide("pile3", .snowPile(100), at: pt(2350, 1820), decoy: Draw.mouse())
        b.hide("pile4", .snowPile(105), at: pt(2860, 1560))
        b.hide("pile5", .snowPile(100), at: pt(900, 1060))

        // 나무·눈사람
        b.scatter(40, in: CGRect(x: 0, y: 690, width: W, height: 60), gap: -10, where: land) { r, p in
            Sprite(fig: Draw.pine(r.r(130, 190), r.pick([Pal.pineGreen, Pal.leafDark]), snow: true), pos: p)
        }
        b.scatter(36, in: CGRect(x: 0, y: 760, width: W, height: 1240), gap: 16, where: land) { r, p in
            Sprite(fig: Draw.pine(r.r(110, 170), r.pick([Pal.pineGreen, Pal.leafDark]), snow: true), pos: p)
        }
        b.scatter(8, in: CGRect(x: 0, y: 760, width: W, height: 1240), gap: 14, where: land) { r, p in
            Sprite(fig: Draw.snowman(hat: false, scarf: r.pick(Pal.calm)), pos: p, pokable: true)
        }
        b.scatter(12, in: CGRect(x: 0, y: 760, width: W, height: 1240), gap: 6, where: land) { r, p in
            Sprite(fig: Draw.snowPile(r.r(45, 70)), pos: p)
        }

        // 얼음 위
        b.scatter(14, in: CGRect(x: pond.x - prx, y: pond.y - pry, width: prx * 2, height: pry * 2), gap: 4,
                  where: { inPond($0, -170) }) { r, p in
            var l = Looks.random(&r, kid: r.chance(0.4), winter: true)
            l.held = .none
            return Sprite(fig: Draw.person(l, .walk), pos: p, scale: r.chance(0.4) ? 0.78 : 1,
                          motion: .walk(range: r.r(50, 120), speed: r.r(22, 34)), phase: r.unit(), pokable: true)
        }

        // 동물·썰매
        b.scatter(4, in: CGRect(x: 2100, y: 1580, width: 880, height: 400), gap: 6, where: land) { r, p in
            Sprite(fig: Draw.reindeer(redNose: false), pos: p, flip: r.chance(0.5),
                   motion: .walk(range: r.r(30, 70), speed: 10), phase: r.unit(), pokable: true)
        }
        b.scatter(4, in: CGRect(x: 0, y: 1640, width: 950, height: 340), gap: 6, where: land) { r, p in
            var kid = Looks.random(&r, kid: true, winter: true)
            kid.held = .none
            return Sprite(fig: Draw.sled(r.pick(Pal.calm), rider: Draw.person(kid, .wave)), pos: p, scale: 1.1, pokable: true)
        }
        b.scatter(2, in: CGRect(x: 0, y: 760, width: W, height: 1240), gap: 6, where: land) { r, p in
            Sprite(fig: Draw.dog(Pal.c("#f5f5f5"), ear: Pal.c("#8d5f3c"), scarf: r.pick(Pal.calm)), pos: p,
                   motion: .walk(range: 80, speed: 22), phase: r.unit(), pokable: true)
        }
        b.scatter(5, in: CGRect(x: 0, y: 480, width: W, height: 500), gap: 0) { r, p in
            Sprite(fig: Draw.bird(r.pick([Pal.c("#d84a3a"), Pal.c("#8a6a52")]), flying: true), pos: p,
                   motion: .fly(range: r.r(150, 300), speed: r.r(50, 80)), phase: r.unit())
        }
        b.scatter(36, in: CGRect(x: 0, y: 760, width: W, height: 1240), gap: 6, where: land) { r, p in crowdPerson(&r, p, winter: true) }

        // 배경: 산·눈 그늘·눈송이
        var shades: [(CGPoint, CGFloat)] = []
        for _ in 0..<40 { shades.append((pt(b.rng.r(0, W), b.rng.r(520, H)), b.rng.r(60, 160))) }
        var flakes: [(CGFloat, CGFloat, CGFloat, CGFloat)] = []
        for _ in 0..<700 { flakes.append((b.rng.r(0, W), b.rng.r(0, H), b.rng.r(2.5, 5), b.rng.r(18, 40))) }
        let mountains: [(CGFloat, CGFloat, CGFloat)] = [(300, 260, 360), (900, 200, 300), (1500, 280, 420), (2150, 220, 340), (2750, 250, 380)]

        return b.build(id: "winter", title: "눈 오는 겨울 마을", blurb: "선물·이글루·눈더미를 눌러 봐요", difficulty: 2, start: pt(1500, 1150), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 500)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#cfdff0"), Pal.c("#eef4fa")]), startPoint: .zero, endPoint: pt(0, 500)))
            for m in mountains {
                let base: CGFloat = 480
                ctx.blob(Sh.poly([pt(m.0 - m.2, base), pt(m.0, base - m.1 - 140), pt(m.0 + m.2, base)]), Pal.c("#e6eef7"), 2.4)
                ctx.blob(Sh.poly([pt(m.0 - m.2 * 0.3, base - m.1 - 140 + (m.1 + 140) * 0.3), pt(m.0, base - m.1 - 140),
                                  pt(m.0 + m.2 * 0.3, base - m.1 - 140 + (m.1 + 140) * 0.3),
                                  pt(m.0 + m.2 * 0.1, base - m.1 - 140 + (m.1 + 140) * 0.24),
                                  pt(m.0 - m.2 * 0.1, base - m.1 - 140 + (m.1 + 140) * 0.32)]), .white, 2)
            }
            ctx.fill(Path(CGRect(x: 0, y: 470, width: W, height: H - 470)), with: .color(Pal.c("#f8fbfe")))
            ctx.ink(Sh.seg(0, 470, W, 470), 2.4)
            for s in shades {
                ctx.fill(Sh.oval(s.0.x, s.0.y, s.1, s.1 * 0.25), with: .color(Pal.c("#edf3f9")))
            }
            ctx.blob(Sh.oval(pond.x, pond.y, prx, pry), Pal.ice, 3)
            ctx.ink(Sh.oval(pond.x, pond.y + 6, prx - 30, pry - 20), 2, Color.white.opacity(0.8))
            for i in 0..<12 {
                let a = Double(i) * 1.1
                let x = pond.x + CGFloat(cos(a * 1.7)) * prx * 0.6
                let y = pond.y + CGFloat(sin(a * 2.3)) * pry * 0.6
                ctx.ink(Sh.seg(x - 24, y + 8, x + 24, y - 8), 2, Color.white)
            }
        }, overlay: { ctx, t, vis in
            let fv = vis.insetBy(dx: -10, dy: -10)
            for f in flakes {
                let y = (f.1 + CGFloat(t) * f.3).truncatingRemainder(dividingBy: H)
                let x = f.0 + CGFloat(sin(t * 0.8 + Double(f.0))) * 12
                guard fv.contains(pt(x, y)) else { continue }
                ctx.fill(Sh.circle(x, y, f.2), with: .color(.white))
                ctx.stroke(Sh.circle(x, y, f.2), with: .color(Pal.c("#b9cfe0")), lineWidth: 1)
            }
        })
    }

    // MARK: - 4. 정글 입구

    static func jungleGate() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 59, size: CGSize(width: W, height: H))
        let pond = pt(1960, 1240)
        let prx: CGFloat = 300
        let pry: CGFloat = 130
        func inPond(_ p: CGPoint, _ m: CGFloat = 0) -> Bool {
            let dx = (p.x - pond.x) / (prx + m)
            let dy = (p.y - pond.y) / (pry + m)
            return dx * dx + dy * dy < 1
        }
        func clearing(_ p: CGPoint) -> Bool {
            let dx = (p.x - 1400) / 980
            let dy = (p.y - 1280) / 620
            return dx * dx + dy * dy < 1 && !inPond(p, 40)
        }

        b.add(Sprite(fig: Draw.palm(210), pos: pt(380, 1680)))
        b.target("parrot", "빨간 앵무새", "왼쪽 야자수 꼭대기에 앉아 있어요",
                 Sprite(fig: Draw.bird(Pal.red, flying: false), pos: pt(380, 1681), scale: 1.3, lift: 150))
        b.target("taeri", "태리", "빈터 한가운데에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(1180, 1500), scale: 0.85))
        b.target("bananam", "바나나 원숭이", "빈 손인 원숭이들 사이에 있어요",
                 Sprite(fig: Draw.monkey(bananas: true), pos: pt(1500, 1680), motion: .walk(range: 50, speed: 14)))
        b.hide("bush-snake", .bush(120, Pal.leafDark), at: pt(760, 1180))
        b.target("snake", "초록 뱀", "입구 왼쪽 덤불을 눌러 봐요",
                 Sprite(fig: Draw.snake(), pos: .zero, scale: 0.85), inside: "bush-snake")
        b.hide("tent-nap", .tent(Pal.c("#d7c39a")), at: pt(1680, 1040))
        b.target("napper", "낮잠 탐험가", "베이지색 텐트 안에서 자고 있어요",
                 Sprite(fig: Draw.sleeper(Pal.c("#6a7bd1")), pos: .zero), inside: "tent-nap")
        b.target("panda", "대숲 판다", "오른쪽 키 큰 풀 아래에 앉았어요",
                 Sprite(fig: Draw.panda(), pos: pt(2580, 1560)))
        b.add(Sprite(fig: Draw.lilypad(), pos: pond))
        b.target("frog", "연잎 개구리", "작은 연못 한가운데예요",
                 Sprite(fig: Draw.frog(), pos: pt(pond.x, pond.y + 1), lift: 3))
        b.target("lantern", "등불 탐험가", "빈터 아래쪽을 걷고 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#c4a36a"); $0.bottom = Pal.c("#5a4a42"); $0.hat = .cap(Pal.c("#efe2a8"))
                     $0.held = .lantern; $0.skin = Pal.skins[2]
                 }, .walk), pos: pt(1680, 1760), motion: .walk(range: 70, speed: 16)))

        b.hide("bush2", .bush(100, Pal.leaf), at: pt(1040, 980), decoy: Draw.mouse())
        b.hide("bush3", .bush(110, Pal.leafLight), at: pt(2360, 1080), decoy: Draw.snail())
        b.hide("tent2", .tent(Pal.c("#6a9fd8")), at: pt(1320, 980))

        b.scatter(3, in: CGRect(x: 1280, y: 1500, width: 520, height: 280), gap: 8, where: { clearing($0) }) { r, p in
            Sprite(fig: Draw.monkey(), pos: p, flip: r.chance(0.5), motion: .hop, phase: r.unit(), pokable: true)
        }
        b.scatter(16, in: CGRect(x: 0, y: 520, width: W, height: 1480), gap: 10, where: { !clearing($0) && !inPond($0, 20) && $0.y > 560 }) { r, p in
            if r.chance(0.55) { return Sprite(fig: Draw.palm(r.r(160, 230)), pos: p) }
            return randomTree(&r, p)
        }
        b.scatter(18, in: CGRect(x: 700, y: 900, width: 1500, height: 900), gap: 0, where: { clearing($0) }) { r, p in
            Sprite(fig: Draw.flowers([r.pick([Pal.pink, Pal.yellow, Pal.c("#ffffff"), Pal.orange])]), pos: p)
        }
        b.scatter(14, in: CGRect(x: 80, y: 700, width: W - 160, height: 1200), gap: 6, where: { clearing($0) }) { r, p in
            crowdPerson(&r, p)
        }
        b.scatter(5, in: CGRect(x: 0, y: 200, width: W, height: 360), gap: 0) { r, p in
            Sprite(fig: Draw.bird(r.pick([Pal.c("#a0704a"), Pal.leafDark, Pal.blue]), flying: true), pos: p,
                   motion: .fly(range: r.r(140, 260), speed: r.r(46, 70)), phase: r.unit())
        }

        var tufts: [CGPoint] = []
        for _ in 0..<180 {
            let p = pt(b.rng.r(0, W), b.rng.r(500, H))
            if !inPond(p, 10) { tufts.append(p) }
        }
        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(240, 120, 1.1), (980, 180, 0.9), (1700, 100, 1.3), (2500, 170, 1.0)]

        return b.build(id: "jungle-gate", title: "정글 입구", blurb: "야자수와 빈터에서 쉬워 보여요", difficulty: 1, start: pt(1400, 1300), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 520)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#b7e3f6"), Pal.c("#e7f8e4")]), startPoint: .zero, endPoint: pt(0, 520)))
            clouds(ctx, t, W, cloudList)
            ctx.fill(Path(CGRect(x: 0, y: 480, width: W, height: H - 480)), with: .color(Pal.c("#b6dd8c")))
            ctx.ink(Sh.seg(0, 480, W, 480), 2.4)
            ctx.blob(Sh.oval(pond.x, pond.y, prx, pry), Pal.water, 3)
            ctx.ink(Sh.oval(pond.x, pond.y + 4, prx - 24, pry - 16), 2, Pal.waterDark.opacity(0.6))
            for i in 0..<10 {
                let x = 2320 + CGFloat(i) * 62
                ctx.blob(Sh.rect(x, 980, 10, 620, 4), Pal.c("#7cb86a"), 1.6)
                ctx.blob(Sh.oval(x + 4, 1000, 22, 8), Pal.leaf, 1.4)
            }
            let tv = vis.insetBy(dx: -20, dy: -20)
            for p in tufts where tv.contains(p) { tuft(ctx, p, Pal.c("#6ea85a")) }
        })
    }

    // MARK: - 5. 울창한 정글

    static func jungle() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 71, size: CGSize(width: W, height: H))
        func riverY(_ x: CGFloat) -> CGFloat { 1040 + CGFloat(sin(Double(x / 450))) * 120 }
        func inRiver(_ p: CGPoint, _ m: CGFloat = 0) -> Bool {
            abs(p.y - riverY(p.x)) < 82 + m && p.x > 40 && p.x < W - 40
        }
        func onPath(_ p: CGPoint) -> Bool { abs(p.y - 1640) < 64 && p.x > 80 && p.x < W - 80 }
        func land(_ p: CGPoint) -> Bool { p.y > 500 && !inRiver(p, 24) && !onPath(p) }

        b.add(Sprite(fig: Draw.tree(78, Pal.leafDark), pos: pt(460, 860)))
        b.target("climber", "나무에 오른 아이", "강 건너 큰 나무 꼭대기를 봐요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#e86f8a"); $0.hairStyle = .short; $0.cheeks = true; $0.bottom = Pal.c("#3d5a80")
                 }, .wave), pos: pt(460, 861), scale: 0.62, lift: 155))
        b.add(Sprite(fig: Draw.palm(190), pos: pt(1720, 820)))
        b.target("parrot", "빨간 앵무새", "강 위 야자수에 빨간 새 한 마리",
                 Sprite(fig: Draw.bird(Pal.red, flying: false), pos: pt(1720, 821), scale: 1.25, lift: 136))
        b.target("taeri", "태리", "아래 흙길에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(560, 1640), scale: 0.82))
        b.target("bananam", "바나나 원숭이", "빈손 원숭이 사이에 바나나를 들고 있어요",
                 Sprite(fig: Draw.monkey(bananas: true), pos: pt(1240, 1420), motion: .walk(range: 60, speed: 16)))
        b.target("panda", "숨은 판다", "오른쪽 대나무 숲 아래를 살펴봐요",
                 Sprite(fig: Draw.panda(), pos: pt(2680, 1760)))
        b.hide("bush-snake", .bush(124, Pal.leafDark), at: pt(880, 1840))
        b.target("snake", "덤불 속 뱀", "길 아래 짙은 덤불을 눌러 봐요",
                 Sprite(fig: Draw.snake(), pos: .zero, scale: 0.82), inside: "bush-snake")
        b.hide("tent-nap", .tent(Pal.c("#d7c39a")), at: pt(1860, 1460), occScale: 0.85)
        b.target("napper", "낮잠 탐험가", "베이지 텐트 안에서 쿨쿨 자요",
                 Sprite(fig: Draw.sleeper(Pal.c("#5aa6a0")), pos: .zero), inside: "tent-nap")
        b.target("nest", "알 둥지", "왼쪽 풀숲의 작은 둥지예요",
                 Sprite(fig: Draw.nest(), pos: pt(280, 1360), scale: 1.35))
        let croc = pt(1540, riverY(1540))
        b.target("croc", "빙글 악어", "구불구불한 강물 한가운데",
                 Sprite(fig: Draw.crocodile(), pos: croc, motion: .walk(range: 70, speed: 12)))
        let pad = pt(2140, riverY(2140))
        b.add(Sprite(fig: Draw.lilypad(), pos: pad))
        b.target("frog", "연잎 개구리", "강 오른쪽 연잎 위예요",
                 Sprite(fig: Draw.frog(), pos: pt(pad.x, pad.y + 1), lift: 3))
        b.target("lantern", "등불 탐험가", "흙길을 따라 등불을 들고 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#c4a36a"); $0.bottom = Pal.c("#5a4a42"); $0.hat = .cap(Pal.c("#efe2a8")); $0.held = .lantern
                 }, .walk), pos: pt(2280, 1640), motion: .walk(range: 110, speed: 16)))
        b.hide("box-mouse", .box, at: pt(2460, 1560))
        b.target("boxmouse", "짐 상자 생쥐", "대나무 앞 상자를 열어 봐요",
                 Sprite(fig: Draw.mouse(), pos: .zero), inside: "box-mouse")

        b.hide("bush2", .bush(100, Pal.leaf), at: pt(640, 1500), decoy: Draw.mouse())
        b.hide("bush3", .bush(110, Pal.leafLight), at: pt(1320, 1760), decoy: Draw.snail())
        b.hide("bush4", .bush(105, Pal.leafDark), at: pt(2060, 1820))
        b.hide("tent2", .tent(Pal.c("#6a9fd8")), at: pt(1080, 1500), decoy: Draw.bird(Pal.c("#8a8a8a"), flying: false))
        b.hide("tent3", .tent(Pal.c("#8bc34a")), at: pt(2620, 1280))

        b.scatter(7, in: CGRect(x: 900, y: 1280, width: 900, height: 280), gap: 8, where: land) { r, p in
            Sprite(fig: Draw.monkey(), pos: p, flip: r.chance(0.5),
                   motion: r.chance(0.5) ? .hop : .walk(range: 40, speed: 14), phase: r.unit(), pokable: true)
        }
        b.scatter(28, in: CGRect(x: 0, y: 520, width: 2300, height: 220), gap: -8, where: land) { r, p in
            Sprite(fig: Draw.palm(r.r(150, 220)), pos: p)
        }
        b.scatter(36, in: CGRect(x: 0, y: 700, width: 2300, height: 1250), gap: 18, where: land) { r, p in
            if r.chance(0.4) { return Sprite(fig: Draw.palm(r.r(140, 200)), pos: p) }
            return randomTree(&r, p)
        }
        b.scatter(22, in: CGRect(x: 0, y: 700, width: 2300, height: 1250), gap: 8, where: land) { r, p in
            Sprite(fig: Draw.bush(r.r(64, 100), r.pick([Pal.leaf, Pal.leafDark, Pal.leafLight])), pos: p)
        }
        b.scatter(8, in: CGRect(x: 120, y: 900, width: 2500, height: 360), gap: 4, where: { inRiver($0, -30) }) { r, p in
            Sprite(fig: Draw.duck(r.chance(0.15) ? Pal.c("#f6e27a") : .white), pos: p,
                   motion: .walk(range: r.r(24, 50), speed: r.r(8, 12)), phase: r.unit(), pokable: true)
        }
        b.scatter(30, in: CGRect(x: 40, y: 1100, width: W - 80, height: 860), gap: 6, where: land) { r, p in crowdPerson(&r, p) }
        b.scatter(6, in: CGRect(x: 0, y: 180, width: W, height: 360), gap: 0) { r, p in
            Sprite(fig: Draw.bird(r.pick([Pal.pink, Pal.yellow, Pal.c("#a0704a")]), flying: true), pos: p,
                   motion: .fly(range: r.r(160, 280), speed: r.r(48, 74)), phase: r.unit())
        }
        b.scatter(16, in: CGRect(x: 200, y: 1700, width: 2000, height: 260), gap: 0, where: land) { r, p in
            Sprite(fig: Draw.flowers([r.pick([Pal.pink, Pal.orange, Pal.c("#ffffff")])]), pos: p)
        }

        var tufts: [CGPoint] = []
        for _ in 0..<240 {
            let p = pt(b.rng.r(0, W), b.rng.r(500, H))
            if !inRiver(p, 10) { tufts.append(p) }
        }
        var river = Path()
        river.move(to: pt(-80, riverY(-80)))
        for i in 0...70 {
            let x = -80 + CGFloat(i) / 70 * (W + 160)
            river.addLine(to: pt(x, riverY(x)))
        }
        var dirt = Path()
        dirt.move(to: pt(-40, 1660))
        dirt.addCurve(to: pt(W + 40, 1620), control1: pt(900, 1560), control2: pt(1900, 1740))
        let vines: [CGFloat] = [180, 620, 1100, 1540, 1980, 2860]
        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(300, 90, 1.0), (1200, 150, 1.2), (2100, 80, 0.85)]

        return b.build(id: "jungle", title: "울창한 정글", blurb: "강과 대나무 숲을 살펴봐요", difficulty: 3, start: pt(1400, 1400), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 460)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#9fd4ef"), Pal.c("#d7f0c8")]), startPoint: .zero, endPoint: pt(0, 460)))
            clouds(ctx, t, W, cloudList)
            ctx.fill(Path(CGRect(x: 0, y: 430, width: W, height: H - 430)), with: .color(Pal.c("#8ec96b")))
            ctx.ink(Sh.seg(0, 430, W, 430), 2.4)
            for i in 0..<14 {
                let x = 2140 + CGFloat(i) * 58
                ctx.blob(Sh.rect(x, 520, 9, 1280, 4), Pal.c("#6eaf5c"), 1.5)
                ctx.blob(Sh.oval(x + 4, 560 + CGFloat(i % 3) * 30, 20, 7), Pal.leafDark, 1.3)
            }
            ctx.stroke(river, with: .color(Pal.water), style: StrokeStyle(lineWidth: 168, lineCap: .round, lineJoin: .round))
            ctx.stroke(river, with: .color(Pal.waterDark.opacity(0.55)), style: StrokeStyle(lineWidth: 10, lineCap: .round))
            let sway = CGFloat(sin(t)) * 10
            for (i, vx) in vines.enumerated() {
                ctx.ink(Sh.curve(vx, 400, vx + 30 + sway, 780, vx - 16, 1180 + CGFloat(i % 3) * 40), 3.2, Pal.leafDark)
            }
            ctx.stroke(dirt, with: .color(Pal.dirt), style: StrokeStyle(lineWidth: 74, lineCap: .round))
            ctx.ink(dirt, 2.2, Pal.c("#d3bb8c"))
            let tv = vis.insetBy(dx: -20, dy: -20)
            for p in tufts where tv.contains(p) { tuft(ctx, p, Pal.c("#5f9a49")) }
        })
    }

    // MARK: - 6. 나무 위 산책로

    static func treetop() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 83, size: CGSize(width: W, height: H))
        let high: CGFloat = 760
        let mid: CGFloat = 1160
        let low: CGFloat = 1580

        b.target("taeri", "태리", "가장 높은 다리에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(720, high), scale: 0.82))
        b.target("lantern", "등불 탐험가", "높은 다리 오른쪽을 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#c4a36a"); $0.bottom = Pal.c("#5a4a42"); $0.hat = .cap(Pal.c("#efe2a8")); $0.held = .lantern
                 }, .walk), pos: pt(2100, high), motion: .walk(range: 80, speed: 15)))
        b.target("flagkid", "깃발 든 아이", "높은 다리 맨 끝이에요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#f39a3d"); $0.hairStyle = .spiky; $0.held = .flag(Pal.c("#4cb07a")); $0.cheeks = true
                 }), pos: pt(2680, high), scale: 0.78))
        b.target("bananam", "바나나 원숭이", "가운데 다리, 빈손 원숭이 사이",
                 Sprite(fig: Draw.monkey(bananas: true), pos: pt(980, mid)))
        b.hide("bush-snake", .bush(112, Pal.leafDark), at: pt(1680, mid))
        b.target("snake", "다리 위 뱀", "가운데 다리의 덤불을 눌러 봐요",
                 Sprite(fig: Draw.snake(), pos: .zero, scale: 0.8), inside: "bush-snake")
        b.target("nest", "나뭇가지 둥지", "가운데 다리에 놓인 작은 둥지",
                 Sprite(fig: Draw.nest(), pos: pt(2260, mid), scale: 1.3))
        b.add(Sprite(fig: Draw.bench(), pos: pt(1240, low)))
        b.target("reader", "책 읽는 아이", "아래 다리 의자에 앉았어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#9b6fd6"); $0.hairStyle = .long; $0.hair = Pal.hairs[2]; $0.held = .book; $0.cheeks = true
                 }, .sit), pos: pt(1240, low + 1), scale: 0.82))
        b.hide("tent-nap", .tent(Pal.c("#d7c39a")), at: pt(1980, low), occScale: 0.8)
        b.target("napper", "나무집 낮잠", "아래 다리의 베이지 텐트를 열어요",
                 Sprite(fig: Draw.sleeper(Pal.c("#6a7bd1")), pos: .zero), inside: "tent-nap")
        b.add(Sprite(fig: Draw.palm(200), pos: pt(520, low)))
        b.target("parrot", "야자수 앵무새", "아래 다리 왼쪽 야자수 꼭대기",
                 Sprite(fig: Draw.bird(Pal.red, flying: false), pos: pt(520, low + 1), scale: 1.25, lift: 142))
        b.target("panda", "나뭇잎 판다", "아래 다리 끝, 숲 속에 앉았어요",
                 Sprite(fig: Draw.panda(), pos: pt(2620, low)))
        b.target("ropeCat", "줄 위의 고양이", "가운데 다리 기둥 옆이에요",
                 Sprite(fig: Draw.cat(Pal.c("#f2a65a")), pos: pt(640, mid), flip: true))

        b.hide("bush2", .bush(100, Pal.leaf), at: pt(1480, high), decoy: Draw.mouse())
        b.hide("bush3", .bush(100, Pal.leafLight), at: pt(860, low), decoy: Draw.snail())
        b.hide("tent2", .tent(Pal.c("#8bc34a")), at: pt(2360, low))

        b.scatter(4, in: CGRect(x: 1100, y: mid - 6, width: 700, height: 14), gap: 10) { r, p in
            Sprite(fig: Draw.monkey(), pos: p, flip: r.chance(0.5), motion: .hop, phase: r.unit(), pokable: true)
        }
        for y in [high, mid, low] {
            b.scatter(12, in: CGRect(x: 180, y: y - 6, width: 2600, height: 14), gap: 8) { r, p in crowdPerson(&r, p) }
        }
        b.scatter(5, in: CGRect(x: 0, y: 180, width: W, height: 420), gap: 0) { r, p in
            Sprite(fig: Draw.bird(r.pick([Pal.c("#a0704a"), Pal.blue, Pal.c("#8a8a8a")]), flying: true), pos: p,
                   motion: .fly(range: r.r(180, 320), speed: r.r(50, 80)), phase: r.unit())
        }
        b.scatter(8, in: CGRect(x: 200, y: low + 40, width: 2600, height: 80), gap: 4) { _, p in
            Sprite(fig: Draw.bush(70, Pal.leafDark), pos: p)
        }

        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(200, 140, 1.2), (900, 220, 0.9), (1600, 110, 1.35), (2400, 200, 1.05)]
        let trunks: [CGFloat] = [160, 520, 900, 1280, 1660, 2040, 2420, 2780]

        return b.build(id: "treetop", title: "나무 위 산책로", blurb: "다리 세 층을 오르락내리락", difficulty: 2, start: pt(1500, mid), background: { ctx, t, _ in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: H)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#b9e2f8"), Pal.c("#e7f6e0")]), startPoint: .zero, endPoint: pt(0, H)))
            clouds(ctx, t, W, cloudList)
            ctx.merged([Sh.oval(400, 1860, 520, 160), Sh.oval(1200, 1900, 640, 180), Sh.oval(2100, 1860, 700, 170),
                        Sh.oval(2800, 1920, 480, 150)], Pal.c("#3f8f45"), 2)
            for x in trunks {
                ctx.blob(Sh.rect(x, 280, 34, 1620, 10), Pal.c("#8d6240"))
                ctx.blob(Sh.circle(x + 16, 260, 70), Pal.leaf, 2)
                ctx.blob(Sh.circle(x - 30, 340, 54), Pal.leafDark, 2)
                ctx.blob(Sh.circle(x + 64, 330, 50), Pal.leafLight, 2)
            }
            let walks: [(CGFloat, CGFloat, CGFloat)] = [(140, high, 2720), (240, mid, 2540), (100, low, 2780)]
            for (x, y, w) in walks {
                var post: CGFloat = x + 80
                while post < x + w {
                    ctx.ink(Sh.seg(post, y + 16, post, 1960), 5, Pal.woodDark)
                    post += 360
                }
                ctx.blob(Sh.rect(x, y, w, 18, 4), Pal.wood)
                ctx.ink(Sh.seg(x, y + 8, x + w, y + 8), 1.4, Pal.woodDark)
            }
            ctx.ink(Sh.curve(1500, high + 16, 1560, (high + mid) / 2 + 40, 1620, mid), 3, Pal.c("#c4a36a"))
            ctx.ink(Sh.curve(1540, high + 16, 1600, (high + mid) / 2 + 30, 1660, mid), 3, Pal.c("#c4a36a"))
            ctx.ink(Sh.curve(900, mid + 16, 980, (mid + low) / 2 + 36, 1040, low), 3, Pal.c("#c4a36a"))
            ctx.ink(Sh.curve(940, mid + 16, 1020, (mid + low) / 2 + 28, 1080, low), 3, Pal.c("#c4a36a"))
        })
    }
}
