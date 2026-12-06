import SwiftUI

// 새 숨은그림 장소. `SeekScenes.all`에만 끼워 넣으면 앱에 나타나요.
// 만드는 순서: 목표물 → 숨는 곳 → 꾸밈(scatter) → background.

enum SeekScenesExtra {

    // MARK: - 햇살 바닷가 (쉬움)

    static func beach() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 101, size: CGSize(width: W, height: H))
        let shore: CGFloat = 980
        func onSand(_ p: CGPoint) -> Bool { p.y > shore + 20 && p.y < 1680 }
        func inSea(_ p: CGPoint) -> Bool { p.y > 520 && p.y < shore - 10 }

        b.add(Sprite(fig: Draw.lighthouse(), pos: pt(420, 980)))
        b.target("taeri", "태리", "모래사장 한가운데에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(1400, 1320), scale: 0.85))
        b.target("crab", "빨간 게", "등대 아래 모래를 살펴봐요",
                 Sprite(fig: Draw.crab(), pos: pt(560, 1180), motion: .walk(range: 40, speed: 12)))
        b.target("starfish", "주황 불가사리", "왼쪽 물가 가까운 모래 위예요",
                 Sprite(fig: Draw.starfish(), pos: pt(880, 1100)))
        b.hide("shell1", .shell(110), at: pt(1880, 1240))
        b.target("shellfish", "조개 속 파란 물고기", "큰 분홍 조개를 톡 눌러 봐요",
                 Sprite(fig: Draw.fish(Pal.blue), pos: .zero, scale: 0.85), inside: "shell1")
        b.hide("chest1", .chest, at: pt(2400, 1400))
        b.target("chestcrab", "보물상자 게", "오른쪽 보물상자를 열어 봐요",
                 Sprite(fig: Draw.crab(Pal.orange), pos: .zero, scale: 0.9), inside: "chest1")
        b.target("yellowfish", "노란 물고기", "파도 사이에서 헤엄쳐요",
                 Sprite(fig: Draw.fish(Pal.yellow), pos: pt(1600, 720),
                        motion: .walk(range: 120, speed: 18), phase: 0.2))
        b.target("seagull", "갈매기", "하늘 왼쪽을 날아다녀요",
                 Sprite(fig: Draw.seagull(), pos: pt(900, 420),
                        motion: .fly(range: 220, speed: 55), phase: 0.4))
        b.add(Sprite(fig: Draw.sandcastle(), pos: pt(1100, 1480)))
        b.target("castlecat", "모래성 고양이", "모래성 꼭대기에 앉아 있어요",
                 Sprite(fig: Draw.cat(Pal.c("#f2a65a")), pos: pt(1100, 1481), lift: 62))
        b.target("surfer", "파란 서프보드", "물가에 꽂힌 서프보드예요",
                 Sprite(fig: Draw.surfboard(Pal.blue), pos: pt(2000, 1080)))
        b.target("balloonkid", "빨간 풍선 아이", "모래사장을 따라 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#3fb6c6"); $0.hairStyle = .spiky; $0.held = .balloon(Pal.red); $0.cheeks = true
                 }, .walk), pos: pt(1700, 1500), scale: 0.78, motion: .walk(range: 100, speed: 18)))
        b.target("palmbird", "야자수 앵무새", "오른쪽 야자수 잎을 봐요",
                 Sprite(fig: Draw.bird(Pal.red, flying: false), pos: pt(2680, 1201), scale: 1.25, lift: 150))
        b.add(Sprite(fig: Draw.palm(210), pos: pt(2680, 1200)))

        b.hide("shell2", .shell(95), at: pt(720, 1500), decoy: Draw.snail())
        b.hide("chest2", .chest, at: pt(1280, 1600), decoy: Draw.mouse())
        b.hide("shell3", .shell(100), at: pt(2200, 1560))

        b.add(Sprite(fig: Draw.boat(Pal.c("#f6e27a")), pos: pt(1200, 780),
                     motion: .walk(range: 160, speed: 12), phase: 0.1))
        b.scatter(10, in: CGRect(x: 200, y: 600, width: 2600, height: 320), gap: 8, where: inSea) { r, p in
            Sprite(fig: Draw.fish(r.pick([Pal.c("#5b8def"), Pal.c("#4cb07a"), .white])), pos: p,
                   motion: .walk(range: r.r(40, 90), speed: r.r(10, 18)), phase: r.unit(), pokable: true)
        }
        b.scatter(6, in: CGRect(x: 400, y: 1120, width: 2000, height: 400), gap: 10, where: onSand) { r, p in
            Sprite(fig: Draw.starfish(r.pick([Pal.orange, Pal.pink, Pal.yellow])), pos: p, scale: r.r(0.7, 1), pokable: true)
        }
        b.scatter(5, in: CGRect(x: 300, y: 300, width: 2400, height: 260), gap: 0) { r, p in
            Sprite(fig: Draw.seagull(), pos: p, motion: .fly(range: r.r(140, 280), speed: r.r(45, 70)), phase: r.unit())
        }
        b.scatter(4, in: CGRect(x: 1800, y: 1100, width: 900, height: 400), gap: 20, where: onSand) { r, p in
            Sprite(fig: Draw.palm(r.r(150, 210)), pos: p)
        }
        b.scatter(36, in: CGRect(x: 200, y: 1120, width: 2400, height: 520), gap: 6, where: onSand) { r, p in
            SeekScenes.crowdPerson(&r, p)
        }
        b.scatter(8, in: CGRect(x: 600, y: 700, width: 1800, height: 200), gap: 10, where: inSea) { r, p in
            Sprite(fig: Draw.person(look {
                $0.top = r.pick([Pal.c("#5b8def"), Pal.yellow, Pal.pink]); $0.bottom = Pal.c("#3d5a80")
                $0.hairStyle = .short; $0.cheeks = true
            }, .walk), pos: p, scale: 0.8, motion: .walk(range: 30, speed: 10), phase: r.unit(), pokable: true)
        }

        var foam: [CGPoint] = []
        for _ in 0..<80 { foam.append(pt(b.rng.r(0, W), shore + b.rng.r(-12, 24))) }
        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(260, 120, 1.1), (1100, 180, 0.9), (1900, 100, 1.25), (2600, 160, 1.0)]

        return b.build(id: "beach", title: "햇살 바닷가", blurb: "조개·상자를 열어 바닷속 친구를 만나요", difficulty: 1,
                       start: pt(1500, 1200), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 520)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#9fd4ef"), Pal.c("#dff3fb")]),
                                           startPoint: .zero, endPoint: pt(0, 520)))
            SeekScenes.clouds(ctx, t, W, cloudList)
            ctx.blob(Sh.circle(2700, 140, 54), Pal.yellow, 3)
            ctx.fill(Path(CGRect(x: 0, y: 480, width: W, height: shore - 480)), with: .color(Pal.water))
            for i in 0..<18 {
                let y = 560 + CGFloat(i) * 22
                let s = CGFloat(sin(t * 1.4 + Double(i))) * 12
                ctx.ink(Sh.seg(0, y, W, y + s * 0.05), 1.6, Pal.waterDark.opacity(0.35))
            }
            ctx.fill(Path(CGRect(x: 0, y: shore, width: W, height: H - shore)), with: .color(Pal.c("#f0e0b0")))
            ctx.ink(Sh.seg(0, shore, W, shore), 2.4)
            let tv = vis.insetBy(dx: -20, dy: -20)
            for p in foam where tv.contains(p) {
                ctx.paint(Sh.oval(p.x, p.y + CGFloat(sin(t * 2 + Double(p.x))) * 3, 18, 5), Color.white.opacity(0.75))
            }
            ctx.fill(Path(CGRect(x: 0, y: 1680, width: W, height: H - 1680)), with: .color(Pal.c("#d7c39a")))
        })
    }

    // MARK: - 신나는 농장 (쉬움)

    static func farm() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 113, size: CGSize(width: W, height: H))
        func field(_ p: CGPoint) -> Bool { p.y > 700 && p.y < 1750 }

        b.add(Sprite(fig: Draw.barn(), pos: pt(620, 980)))
        b.add(Sprite(fig: Draw.windmill(), pos: pt(2500, 900)))
        b.target("taeri", "태리", "빨간 헛간 앞에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(820, 1180), scale: 0.85))
        b.target("cow", "얼룩 소", "가운데 풀밭에 서 있어요",
                 Sprite(fig: Draw.cow(), pos: pt(1500, 1280)))
        b.target("chick", "노란 병아리", "헛간 오른쪽을 폴짝폴짝",
                 Sprite(fig: Draw.chicken(), pos: pt(980, 1120), motion: .hop, phase: 0.2))
        b.target("pig", "분홍 돼지", "아래쪽 울타리 근처예요",
                 Sprite(fig: Draw.pig(), pos: pt(1700, 1560), motion: .walk(range: 50, speed: 12)))
        b.hide("hay1", .hay, at: pt(1180, 1040))
        b.target("haymouse", "건초 속 생쥐", "헛간 옆 건초 더미를 눌러 봐요",
                 Sprite(fig: Draw.mouse(), pos: .zero), inside: "hay1")
        b.hide("hay2", .hay, at: pt(2100, 1400))
        b.target("hayrabbit", "건초 속 토끼", "풍차 아래 건초를 열어 봐요",
                 Sprite(fig: Draw.rabbit(Pal.c("#f5f5f5")), pos: .zero), inside: "hay2")
        b.target("tractor", "초록 트랙터", "오른쪽 밭길을 달려요",
                 Sprite(fig: Draw.tractor(Pal.c("#4cb07a")), pos: pt(2200, 1600),
                        motion: .loop(speed: 40)))
        b.target("scarfcrow", "파란 목도리 허수아비", "가운데 높은 곳에서 지켜봐요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#c4a36a"); $0.bottom = Pal.c("#5a4a42"); $0.hat = .cap(Pal.yellow)
                     $0.scarf = Pal.blue; $0.skin = Pal.skins[1]
                 }), pos: pt(1600, 980)))
        b.target("redhen", "빨간 볏 닭", "병아리들보다 왼쪽이에요",
                 Sprite(fig: Draw.chicken(), pos: pt(700, 1400), scale: 1.25))
        b.target("farmdog", "목도리 강아지", "울타리 안을 뛰어다녀요",
                 Sprite(fig: Draw.dog(Pal.c("#e0c9a6"), ear: Pal.c("#a0704a"), scarf: Pal.c("#4cb07a")),
                        pos: pt(1300, 1480), motion: .walk(range: 90, speed: 22)))
        b.hide("box-egg", .box, at: pt(540, 1200))
        b.target("boxchick", "상자 속 병아리", "헛간 문 옆 상자를 열어요",
                 Sprite(fig: Draw.chicken(), pos: .zero, scale: 0.75), inside: "box-egg")

        b.hide("hay3", .hay, at: pt(900, 1600), decoy: Draw.snail())
        b.hide("box2", .box, at: pt(1900, 1120), decoy: Draw.mouse())

        // 울타리
        var fx: CGFloat = 100
        while fx < W - 40 {
            b.add(Sprite(fig: Draw.log(36), pos: pt(fx, 1760), scale: 0.7))
            fx += 70
        }
        b.scatter(8, in: CGRect(x: 1000, y: 1100, width: 900, height: 400), gap: 16, where: field) { r, p in
            Sprite(fig: Draw.cow(), pos: p, flip: r.chance(0.5), pokable: true)
        }
        b.scatter(10, in: CGRect(x: 400, y: 1200, width: 700, height: 350), gap: 8, where: field) { r, p in
            Sprite(fig: Draw.chicken(), pos: p, motion: .hop, phase: r.unit(), pokable: true)
        }
        b.scatter(5, in: CGRect(x: 1600, y: 1400, width: 700, height: 280), gap: 12, where: field) { r, p in
            Sprite(fig: Draw.pig(), pos: p, flip: r.chance(0.5), pokable: true)
        }
        b.scatter(20, in: CGRect(x: 200, y: 720, width: W - 400, height: 200), gap: -6, where: field) { r, p in
            Sprite(fig: Draw.tree(r.r(40, 60), r.pick([Pal.leaf, Pal.leafDark]), fruit: r.chance(0.4) ? Pal.red : nil), pos: p)
        }
        b.scatter(40, in: CGRect(x: 200, y: 1000, width: 2400, height: 700), gap: 6, where: field) { r, p in
            SeekScenes.crowdPerson(&r, p)
        }
        b.scatter(30, in: CGRect(x: 200, y: 1500, width: 2400, height: 220), gap: 0, where: field) { r, p in
            Sprite(fig: Draw.flowers([r.pick([Pal.yellow, Pal.pink, Pal.c("#ffffff")])]), pos: p)
        }
        b.add(Sprite(fig: Draw.tractor(Pal.red), pos: pt(400, 1600), motion: .loop(speed: -35)))
        b.add(Sprite(fig: Draw.tractor(Pal.yellow), pos: pt(1800, 1680), motion: .loop(speed: 32)))

        var tufts: [CGPoint] = []
        for _ in 0..<220 { tufts.append(pt(b.rng.r(0, W), b.rng.r(700, H))) }
        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(300, 130, 1.2), (1200, 90, 1.0), (2100, 160, 1.15), (2800, 110, 0.9)]

        return b.build(id: "farm", title: "신나는 농장", blurb: "건초와 상자 속 동물을 찾아요", difficulty: 1,
                       start: pt(1400, 1200), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 520)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#bfe0f5"), Pal.c("#eef8fb")]),
                                           startPoint: .zero, endPoint: pt(0, 520)))
            SeekScenes.clouds(ctx, t, W, cloudList)
            ctx.blob(Sh.circle(400, 130, 50), Pal.yellow, 3)
            ctx.merged([Sh.oval(500, 500, 600, 120), Sh.oval(1600, 490, 700, 110), Sh.oval(2600, 510, 550, 100)],
                       Pal.c("#d7ecbc"))
            ctx.fill(Path(CGRect(x: 0, y: 500, width: W, height: H - 500)), with: .color(Pal.grass))
            ctx.ink(Sh.seg(0, 500, W, 500), 2.4)
            // 밭고랑
            for i in 0..<8 {
                let y = 1080 + CGFloat(i) * 70
                ctx.ink(Sh.seg(200, y, 2800, y + 8), 3, Pal.c("#c4a36a").opacity(0.45))
            }
            let tv = vis.insetBy(dx: -20, dy: -20)
            for p in tufts where tv.contains(p) { SeekScenes.tuft(ctx, p, Pal.grassDark) }
        })
    }

    // MARK: - 반짝 놀이공원 (보통)

    static func fair() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 127, size: CGSize(width: W, height: H))
        let wheel = pt(2200, 1180)
        func plaza(_ p: CGPoint) -> Bool { p.y > 900 && p.y < 1750 }

        // 관람차 곤돌라 (바퀴 골격은 background)
        for i in 0..<8 {
            let ang = Double(i) / 8 * 2 * Double.pi
            let r: CGFloat = 220
            let cx = wheel.x + CGFloat(cos(ang)) * r
            let cy = wheel.y + CGFloat(sin(ang)) * r
            let cols = [Pal.red, Pal.yellow, Pal.blue, Pal.pink, Pal.c("#4cb07a"), Pal.orange, Pal.c("#9b6fd6"), Pal.c("#3fb6c6")]
            b.add(Sprite(fig: Draw.ferrisCabin(cols[i]), pos: pt(cx, cy + 20), phase: Double(i) / 8))
        }

        b.target("taeri", "태리", "놀이공원 입구 근처에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(700, 1400), scale: 0.85))
        b.target("candy", "솜사탕", "왼쪽 가게 앞에 꽂혀 있어요",
                 Sprite(fig: Draw.cottonCandy(), pos: pt(520, 1180)))
        b.target("balloons", "풍선 카트", "가운데 길을 천천히 밀고 있어요",
                 Sprite(fig: Draw.balloonCart(Pal.red), pos: pt(1300, 1300),
                        motion: .walk(range: 80, speed: 14)))
        b.hide("curtain1", .curtain(Pal.red), at: pt(980, 1100))
        b.target("magician", "마술사", "빨간 커튼 무대를 열어 봐요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#2f2a26"); $0.bottom = Pal.c("#2f2a26"); $0.hat = .topHat
                     $0.held = .flag(Pal.red); $0.skin = Pal.skins[1]
                 }, .wave), pos: .zero, scale: 0.85), inside: "curtain1")
        b.hide("chest-fair", .chest, at: pt(1600, 1500))
        b.target("prize", "상자 속 왕관 고양이", "길 위 보물상자를 열어요",
                 Sprite(fig: Draw.cat(Pal.c("#f2a65a"), crown: true), pos: .zero), inside: "chest-fair")
        b.target("icecream", "아이스크림 아저씨", "관람차 왼쪽을 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#5aa6a0"); $0.hairStyle = .bald; $0.held = .iceCream; $0.skin = Pal.skins[2]
                 }, .walk), pos: pt(1900, 1450), motion: .walk(range: 70, speed: 16)))
        b.target("flagkid", "초록 깃발 아이", "입구 오른쪽 끝이에요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#f39a3d"); $0.hairStyle = .short; $0.held = .flag(Pal.c("#4cb07a")); $0.cheeks = true
                 }), pos: pt(400, 1550), scale: 0.78))
        b.target("wheelbird", "관람차 위 노란 새", "큰 바퀴 제일 위를 봐요",
                 Sprite(fig: Draw.bird(Pal.yellow, flying: false), pos: pt(wheel.x, wheel.y - 230), scale: 1.3))
        b.hide("box-fair", .box, at: pt(2500, 1500))
        b.target("fairmouse", "상자 생쥐", "관람차 오른쪽 상자를 열어 봐요",
                 Sprite(fig: Draw.mouse(), pos: .zero), inside: "box-fair")
        b.target("pinkumb", "분홍 우산", "광장 아래쪽을 걸어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.c("#9b6fd6"); $0.dress = true; $0.hairStyle = .long
                     $0.hair = Pal.hairs[3]; $0.held = .umbrella(Pal.pink)
                 }, .walk), pos: pt(1100, 1600), motion: .walk(range: 90, speed: 14)))
        b.target("ticket", "노란 모자 안내원", "무대와 관람차 사이에 서 있어요",
                 Sprite(fig: Draw.person(look {
                     $0.top = Pal.red; $0.bottom = Pal.c("#3d5a80"); $0.hat = .cap(Pal.yellow); $0.skin = Pal.skins[1]
                 }), pos: pt(1700, 1200)))

        b.hide("curtain2", .curtain(Pal.blue), at: pt(600, 1200), decoy: Draw.rabbit(Pal.c("#f4c4d4")))
        b.hide("box2", .box, at: pt(1450, 1180), decoy: Draw.snail())

        for (i, sx) in ([380, 700, 1500] as [CGFloat]).enumerated() {
            let cols = [Pal.red, Pal.yellow, Pal.c("#9b6fd6")]
            b.add(Sprite(fig: Draw.stall(cols[i], goods: [Pal.pink, Pal.yellow]), pos: pt(sx, 1080)))
        }
        b.scatter(55, in: CGRect(x: 200, y: 1100, width: 2400, height: 600), gap: 5, where: plaza) { r, p in
            SeekScenes.crowdPerson(&r, p)
        }
        b.scatter(6, in: CGRect(x: 200, y: 300, width: 2400, height: 280), gap: 0) { r, p in
            Sprite(fig: Draw.bird(r.pick([Pal.c("#a0704a"), Pal.blue]), flying: true), pos: p,
                   motion: .fly(range: r.r(150, 280), speed: r.r(50, 75)), phase: r.unit())
        }
        b.scatter(4, in: CGRect(x: 800, y: 1400, width: 1200, height: 250), gap: 10, where: plaza) { r, p in
            Sprite(fig: Draw.dog(r.pick([Pal.c("#e0c9a6"), Pal.c("#f5f5f5")]), ear: Pal.c("#8d5f3c")), pos: p,
                   motion: .walk(range: 60, speed: 20), phase: r.unit(), pokable: true)
        }

        let cloudList: [(CGFloat, CGFloat, CGFloat)] = [(240, 110, 1.0), (1000, 160, 1.2), (1800, 90, 0.95), (2500, 140, 1.1)]

        return b.build(id: "fair", title: "반짝 놀이공원", blurb: "커튼·상자를 열어 무대의 친구를 만나요", difficulty: 2,
                       start: pt(1400, 1300), background: { ctx, t, _ in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: 520)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#f7d6e8"), Pal.c("#dff1fb")]),
                                           startPoint: .zero, endPoint: pt(0, 520)))
            SeekScenes.clouds(ctx, t, W, cloudList)
            ctx.fill(Path(CGRect(x: 0, y: 500, width: W, height: H - 500)), with: .color(Pal.c("#efe5d2")))
            ctx.ink(Sh.seg(0, 500, W, 500), 2.4)
            // 입장 아치
            ctx.blob(Sh.rect(280, 820, 24, 200, 4), Pal.red)
            ctx.blob(Sh.rect(560, 820, 24, 200, 4), Pal.red)
            ctx.blob(Sh.rect(280, 800, 304, 28, 6), Pal.yellow)
            ctx.paint(Sh.rect(320, 806, 220, 16), Pal.red)
            // 관람차 바퀴
            let spin = t * 0.35
            ctx.ink(Sh.circle(wheel.x, wheel.y, 240), 5, Pal.stone)
            ctx.ink(Sh.circle(wheel.x, wheel.y, 120), 3, Pal.stone)
            for i in 0..<8 {
                let a = spin + Double(i) / 8 * 2 * Double.pi
                let x2 = wheel.x + CGFloat(cos(a)) * 240
                let y2 = wheel.y + CGFloat(sin(a)) * 240
                ctx.ink(Sh.seg(wheel.x, wheel.y, x2, y2), 3, Pal.c("#8a96a3"))
            }
            ctx.blob(Sh.circle(wheel.x, wheel.y, 16), Pal.yellow)
            ctx.blob(Sh.rect(wheel.x - 10, wheel.y, 20, 260, 4), Pal.stone)
            // 바닥 무늬
            var gx: CGFloat = 0
            while gx < W {
                ctx.paint(Sh.rect(gx, 900, 40, 850), Pal.c("#e2d5bd").opacity(0.55))
                gx += 80
            }
        })
    }

    // MARK: - 별빛 우주 기지 (조금 더)

    static func space() -> SeekScene {
        let W: CGFloat = 3000
        let H: CGFloat = 2000
        let b = SceneBuilder(seed: 139, size: CGSize(width: W, height: H))
        func onDeck(_ p: CGPoint) -> Bool { p.y > 1100 && p.y < 1750 }

        b.add(Sprite(fig: Draw.rocket(), pos: pt(700, 1400), scale: 1.4))
        b.target("taeri", "태리", "우주선 앞에서 손을 흔들어요",
                 Sprite(fig: Draw.person(Looks.taeri, .wave), pos: pt(900, 1450), scale: 0.85))
        b.target("astro", "하얀 우주인", "가운데 갑판을 걸어요",
                 Sprite(fig: Draw.astronaut(), pos: pt(1500, 1380), motion: .walk(range: 70, speed: 14)))
        b.target("alien", "초록 외계인", "오른쪽 플랫폼에 서 있어요",
                 Sprite(fig: Draw.alien(), pos: pt(2300, 1500), motion: .bob))
        b.target("planet", "고리 행성", "하늘 오른쪽 높은 곳이에요",
                 Sprite(fig: Draw.planet(Pal.c("#d98c5f"), ring: true), pos: pt(2400, 420)))
        b.target("sat", "위성", "왼쪽 하늘을 천천히 지나가요",
                 Sprite(fig: Draw.satellite(), pos: pt(800, 360),
                        motion: .fly(range: 200, speed: 40), phase: 0.3))
        b.hide("crate1", .box, at: pt(1200, 1320))
        b.target("cratealien", "상자 속 외계인", "로켓 옆 상자를 열어 봐요",
                 Sprite(fig: Draw.alien(), pos: .zero, scale: 0.75), inside: "crate1")
        b.hide("door-rocket", .door(Pal.c("#8a96a3")), at: pt(700, 1400))
        b.target("pilot", "로켓 속 조종사", "로켓 문을 톡 눌러 봐요",
                 Sprite(fig: Draw.astronaut(), pos: .zero, scale: 0.8), inside: "door-rocket")
        b.target("blueplanet", "파란 행성", "하늘 한가운데 동그란 별 친구",
                 Sprite(fig: Draw.planet(Pal.blue), pos: pt(1500, 520)))
        b.target("flagastro", "깃발 든 우주인", "갑판 맨 오른쪽이에요",
                 Sprite(fig: Draw.person(look {
                     $0.top = .white; $0.bottom = .white; $0.hat = .beanie(Pal.blue)
                     $0.held = .flag(Pal.red); $0.skin = Pal.skins[2]
                 }), pos: pt(2700, 1420), scale: 0.9))
        b.hide("chest-moon", .chest, at: pt(1800, 1550))
        b.target("mooncat", "상자 속 별 고양이", "갑판 보물상자를 열어 봐요",
                 Sprite(fig: Draw.cat(.white, crown: true), pos: .zero), inside: "chest-moon")
        b.target("yellowstar", "노란 별 새", "로켓 위쪽을 날아다녀요",
                 Sprite(fig: Draw.bird(Pal.yellow, flying: true), pos: pt(1000, 700),
                        motion: .fly(range: 160, speed: 50)))

        b.hide("crate2", .box, at: pt(2000, 1280), decoy: Draw.mouse())
        b.hide("crate3", .box, at: pt(980, 1580), decoy: Draw.snail())

        b.scatter(6, in: CGRect(x: 1100, y: 1200, width: 1400, height: 400), gap: 12, where: onDeck) { r, p in
            Sprite(fig: Draw.astronaut(), pos: p, flip: r.chance(0.4),
                   motion: r.chance(0.5) ? .walk(range: 40, speed: 12) : .none, phase: r.unit(), pokable: true)
        }
        b.scatter(4, in: CGRect(x: 1600, y: 1250, width: 900, height: 350), gap: 14, where: onDeck) { r, p in
            Sprite(fig: Draw.alien(), pos: p, motion: .bob, phase: r.unit(), pokable: true)
        }
        b.scatter(5, in: CGRect(x: 200, y: 280, width: 2600, height: 500), gap: 0) { r, p in
            Sprite(fig: Draw.satellite(), pos: p,
                   motion: .fly(range: r.r(100, 220), speed: r.r(30, 55)), phase: r.unit())
        }
        b.scatter(8, in: CGRect(x: 400, y: 400, width: 2000, height: 400), gap: 20) { r, p in
            Sprite(fig: Draw.planet(r.pick([Pal.pink, Pal.c("#9b6fd6"), Pal.c("#4cb07a"), Pal.orange])),
                   pos: p, scale: r.r(0.45, 0.8))
        }
        b.scatter(28, in: CGRect(x: 400, y: 1200, width: 2000, height: 450), gap: 6, where: onDeck) { r, p in
            var l = Looks.random(&r, kid: r.chance(0.4))
            l.top = .white
            l.bottom = Pal.c("#8a96a3")
            if r.chance(0.3) { l.hat = .beanie(r.pick([Pal.blue, Pal.red, Pal.yellow])) }
            return Sprite(fig: Draw.person(l, r.chance(0.4) ? .walk : .stand), pos: p,
                          scale: r.chance(0.4) ? 0.78 : 1,
                          motion: r.chance(0.4) ? .walk(range: 50, speed: 14) : .none,
                          phase: r.unit(), pokable: true)
        }

        var stars: [(CGFloat, CGFloat, CGFloat)] = []
        for _ in 0..<220 { stars.append((b.rng.r(0, W), b.rng.r(0, 1100), b.rng.r(1.2, 3.2))) }

        return b.build(id: "space", title: "별빛 우주 기지", blurb: "로켓 문과 상자 속 친구를 찾아요", difficulty: 3,
                       start: pt(1500, 1300), background: { ctx, t, vis in
            ctx.fill(Path(CGRect(x: 0, y: 0, width: W, height: H)),
                     with: .linearGradient(Gradient(colors: [Pal.c("#1b1f3b"), Pal.c("#3a2f5b"), Pal.c("#2a4060")]),
                                           startPoint: .zero, endPoint: pt(0, H)))
            let tv = vis.insetBy(dx: -10, dy: -10)
            for s in stars where tv.contains(pt(s.0, s.1)) {
                let twinkle = 0.45 + 0.55 * CGFloat((sin(t * 2 + Double(s.0)) + 1) / 2)
                ctx.paint(Sh.circle(s.0, s.1, s.2), Color.white.opacity(twinkle))
            }
            // 달
            ctx.blob(Sh.circle(400, 280, 70), Pal.c("#f4efe4"), 2)
            ctx.paint(Sh.circle(380, 270, 12), Pal.c("#e2d5bd").opacity(0.5))
            ctx.paint(Sh.circle(420, 300, 8), Pal.c("#e2d5bd").opacity(0.45))
            // 기지 갑판
            ctx.blob(Sh.oval(1500, 1500, 1200, 320), Pal.c("#4a5568"), 3)
            ctx.paint(Sh.oval(1500, 1500, 1000, 240), Pal.c("#5a6578"))
            ctx.ink(Sh.oval(1500, 1500, 700, 140), 2, Pal.c("#8a96a3"))
            for i in 0..<12 {
                let a = Double(i) / 12 * 2 * Double.pi
                let x = 1500 + CGFloat(cos(a)) * 680
                let y = 1500 + CGFloat(sin(a)) * 130
                ctx.paint(Sh.circle(x, y, 4), Pal.yellow.opacity(0.8))
            }
            // 착륙 표시
            ctx.ink(Sh.seg(500, 1480, 900, 1480), 4, Pal.yellow)
            ctx.ink(Sh.seg(700, 1360, 700, 1600), 4, Pal.yellow)
        }, overlay: { ctx, t, vis in
            // 유성
            let mx = (CGFloat(t) * 180).truncatingRemainder(dividingBy: W + 200) - 100
            let my = 200 + (mx / 8)
            ctx.ink(Sh.seg(mx, my, mx - 40, my - 10), 2.5, Color.white.opacity(0.8))
        })
    }
}
