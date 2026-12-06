import SwiftUI

// MARK: - 사람 생김새

enum HairStyle { case short, long, pigtails, bun, bald, spiky }
enum HatKind { case none, cap(Color), crown, beanie(Color), bow(Color), chef, topHat, santa }
enum HeldKind { case none, balloon(Color), umbrella(Color), iceCream, flag(Color), book, lantern }
enum Pose { case stand, walk, wave, sit }

struct Look {
    var skin: Color = Pal.skins[0]
    var top: Color = Pal.shirts[0]
    var bottom: Color = Pal.pants[0]
    var hair: Color = Pal.hairs[0]
    var hairStyle: HairStyle = .short
    var hat: HatKind = .none
    var held: HeldKind = .none
    var dress = false
    var beard = false
    var scarf: Color? = nil
    var cheeks = false
}

func look(_ f: (inout Look) -> Void) -> Look {
    var l = Look()
    f(&l)
    return l
}

enum Looks {
    /// 태리: 노란 원피스 + 빨간 리본 + 양갈래 머리 (모든 장소에 한 번씩 숨어 있어요)
    static let taeri = look {
        $0.skin = Pal.skins[0]
        $0.top = Pal.yellow
        $0.bottom = Pal.cream
        $0.hair = Pal.hairs[0]
        $0.hairStyle = .pigtails
        $0.hat = .bow(Pal.red)
        $0.dress = true
        $0.cheeks = true
    }

    /// 아무나 한 명 (태리·목표물과 겹치지 않는 차림으로)
    static func random(_ r: inout SeededRNG, kid: Bool, winter: Bool = false) -> Look {
        var l = Look()
        l.skin = r.pick(Pal.skins)
        l.top = r.pick(Pal.shirts)
        l.bottom = r.pick(Pal.pants)
        l.hair = r.pick(Pal.hairs)
        l.hairStyle = r.pick(kid ? [.short, .pigtails, .spiky, .long, .bun] : [.short, .short, .long, .bun, .spiky, .bald])
        if l.hairStyle == .spiky {
            // 노란 뾰족 머리는 왕관처럼 보여서 어두운 색만
            l.hair = r.pick([Pal.hairs[0], Pal.hairs[1], Pal.hairs[4], Pal.hairs[5]])
        }
        l.dress = r.chance(kid ? 0.3 : 0.2)
        if winter {
            l.hat = .beanie(r.pick(Pal.shirts))
            if r.chance(0.7) { l.scarf = r.pick(Pal.shirts) }
        } else {
            let roll = r.unit()
            if roll < 0.2 {
                l.hat = .cap(r.pick(Pal.shirts))
            } else if roll < 0.27 {
                l.hat = .beanie(r.pick(Pal.shirts))
            }
        }
        l.cheeks = kid
        return l
    }
}

// MARK: - 그림들

enum Draw {

    // MARK: 사람

    private static func hairCap(_ cy: CGFloat, _ r: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(-r, cy))
        let k: CGFloat = r * 1.36
        p.addCurve(to: pt(r, cy), control1: pt(-r, cy - k), control2: pt(r, cy - k))
        p.addQuadCurve(to: pt(-r, cy), control: pt(0, cy - r * 0.45))
        p.closeSubpath()
        return p
    }

    static func person(_ L: Look, _ pose: Pose = .stand) -> Figure {
        var h: CGFloat = 72
        switch L.held {
        case .balloon: h = 112
        case .umbrella: h = 104
        case .flag: h = 100
        default: break
        }
        switch L.hat {
        case .topHat, .chef, .santa: h = max(h, 88)
        case .crown: h = max(h, 80)
        default: break
        }
        var holding = true
        if case .none = L.held { holding = false }

        return Figure(38, h) { ctx, t in
            let walking = pose == .walk
            let sw: CGFloat = walking ? CGFloat(sin(t * 7)) : 0
            let bob: CGFloat = walking ? abs(sw) * 1.6 : 0
            let c = ctx.moved(0, -bob)

            // 다리
            if pose == .sit {
                c.limb(Sh.seg(-5, -16, -6, -3), L.bottom, 5.5)
                c.limb(Sh.seg(5, -16, 6, -3), L.bottom, 5.5)
                c.blob(Sh.rect(-11, -24, 22, 9, 4), L.bottom, 2)
            } else {
                c.limb(Sh.seg(-5, -22, -5 - sw * 4, -3), L.bottom, 5.5)
                c.limb(Sh.seg(5, -22, 5 + sw * 4, -3), L.bottom, 5.5)
            }
            c.blob(Sh.oval(-6 - sw * 4, -2, 4.5, 2.8), Pal.dark, 1.4)
            c.blob(Sh.oval(6 + sw * 4, -2, 4.5, 2.8), Pal.dark, 1.4)

            // 팔
            let lh = pt(-15 + sw * 3, -24)
            let rh: CGPoint
            if pose == .wave {
                let w = CGFloat(sin(t * 9)) * 4
                rh = pt(18 + w, -62)
            } else if holding {
                rh = pt(14, -32)
            } else {
                rh = pt(15 - sw * 3, -24)
            }
            c.limb(Sh.seg(-9, -41, lh.x, lh.y), L.top, 5)
            c.limb(Sh.seg(9, -41, rh.x, rh.y), L.top, 5)
            c.blob(Sh.circle(lh.x, lh.y, 3.2), L.skin, 1.5)

            // 뒷머리
            switch L.hairStyle {
            case .long: c.blob(Sh.rect(-13, -63, 26, 28, 9), L.hair)
            case .pigtails:
                c.blob(Sh.circle(-13.5, -52, 5.5), L.hair)
                c.blob(Sh.circle(13.5, -52, 5.5), L.hair)
            case .bun: c.blob(Sh.circle(0, -69, 5.5), L.hair)
            default: break
            }

            // 몸
            if L.dress {
                c.blob(Sh.poly([pt(-8, -46), pt(8, -46), pt(14, -17), pt(-14, -17)]), L.top)
            } else {
                c.blob(Sh.rect(-10, -46, 20, 26, 6), L.top)
            }
            if let sc = L.scarf {
                c.blob(Sh.rect(-10, -48, 20, 5, 2.5), sc, 1.8)
                c.blob(Sh.rect(3, -46, 5, 13, 2), sc, 1.8)
            }

            // 얼굴
            c.blob(Sh.circle(0, -56, 11), L.skin)
            switch L.hairStyle {
            case .bald:
                c.blob(Sh.oval(-10.5, -56, 2.4, 4), L.hair, 1.3)
                c.blob(Sh.oval(10.5, -56, 2.4, 4), L.hair, 1.3)
            case .spiky:
                c.blob(Sh.poly([pt(-11.5, -56), pt(-10, -66), pt(-6, -62), pt(-2, -69), pt(2, -63),
                                pt(6, -68), pt(8, -62), pt(11.5, -61), pt(11.5, -56), pt(0, -59)]), L.hair)
            default:
                c.blob(hairCap(-56, 11.6), L.hair)
            }
            c.paint(Sh.circle(-4, -54.5, 1.7), .seekInk)
            c.paint(Sh.circle(4, -54.5, 1.7), .seekInk)
            if L.cheeks {
                c.paint(Sh.circle(-7, -50.5, 2.2), Pal.pink.opacity(0.75))
                c.paint(Sh.circle(7, -50.5, 2.2), Pal.pink.opacity(0.75))
            }
            if L.beard {
                var b = Path()
                b.move(to: pt(-10.5, -53))
                b.addQuadCurve(to: pt(0, -36), control: pt(-11, -40))
                b.addQuadCurve(to: pt(10.5, -53), control: pt(11, -40))
                b.addQuadCurve(to: pt(-10.5, -53), control: pt(0, -47))
                b.closeSubpath()
                c.blob(b, .white, 1.8)
                c.blob(Sh.oval(-3.5, -50, 4, 2.2), .white, 1.4)
                c.blob(Sh.oval(3.5, -50, 4, 2.2), .white, 1.4)
            } else {
                c.ink(Sh.smile(0, -50.5, 3), 1.5)
            }

            hat(c, L.hat)
            heldItem(c, L.held, rh, t)
            c.blob(Sh.circle(rh.x, rh.y, 3.2), L.skin, 1.5)
        }
    }

    private static func hat(_ u: GraphicsContext, _ h: HatKind) {
        switch h {
        case .none:
            break
        case .cap(let col):
            u.blob(Sh.dome(0, -60, 11.8, 9), col)
            u.blob(Sh.rect(0, -62.5, 17, 4, 2), col, 1.8)
        case .crown:
            u.blob(Sh.poly([pt(-9, -64), pt(-10, -78), pt(-4.5, -71), pt(0, -80), pt(4.5, -71), pt(10, -78), pt(9, -64)]), Pal.yellow, 2)
            u.paint(Sh.circle(0, -68, 1.8), Pal.red)
        case .beanie(let col):
            u.blob(Sh.dome(0, -60, 12.2, 11), col)
            u.blob(Sh.rect(-12.5, -63, 25, 5.5, 2.7), col, 1.8)
            u.blob(Sh.circle(0, -75, 4), .white, 1.8)
        case .bow(let col):
            u.blob(Sh.poly([pt(8, -66), pt(-2, -75), pt(-2, -57)]), col, 1.8)
            u.blob(Sh.poly([pt(8, -66), pt(18, -75), pt(18, -57)]), col, 1.8)
            u.blob(Sh.circle(8, -66, 3.2), col, 1.8)
        case .chef:
            u.merged([Sh.circle(-6, -76, 6.5), Sh.circle(0, -80, 7.5), Sh.circle(6, -76, 6.5)], .white, 1.8)
            u.blob(Sh.rect(-9, -73, 18, 9, 2), .white, 1.8)
        case .topHat:
            u.blob(Sh.rect(-9, -87, 18, 23, 2), Pal.dark)
            u.paint(Sh.rect(-9, -70, 18, 4), Pal.red)
            u.blob(Sh.rect(-15, -66, 30, 4.5, 2), Pal.dark, 1.8)
        case .santa:
            u.blob(Sh.poly([pt(-12, -62), pt(12, -62), pt(3, -86)]), Pal.red)
            u.blob(Sh.rect(-13, -66, 26, 6, 3), .white, 1.8)
            u.blob(Sh.circle(3, -86, 4), .white, 1.8)
        }
    }

    private static func heldItem(_ u: GraphicsContext, _ h: HeldKind, _ p: CGPoint, _ t: Double) {
        switch h {
        case .none:
            break
        case .balloon(let col):
            let sway = CGFloat(sin(t * 1.6)) * 3
            let tx = p.x + 6 + sway
            let ty: CGFloat = -86
            u.ink(Sh.curve(p.x, p.y, p.x + 2, -60, tx, ty), 1.3)
            u.blob(Sh.poly([pt(tx, ty - 1), pt(tx - 3, ty + 3), pt(tx + 3, ty + 3)]), col, 1.2)
            u.blob(Sh.oval(tx, ty - 12, 10, 12.5), col)
            u.paint(Sh.oval(tx - 3.5, ty - 16, 2.5, 4), Color.white.opacity(0.7))
        case .umbrella(let col):
            u.ink(Sh.seg(p.x, p.y + 4, p.x, -82), 2.2)
            let cx = p.x
            let by: CGFloat = -80
            var can = Path()
            can.move(to: pt(cx - 28, by))
            can.addCurve(to: pt(cx + 28, by), control1: pt(cx - 28, by - 30), control2: pt(cx + 28, by - 30))
            for i in 0..<4 {
                let x0 = cx + 28 - CGFloat(i) * 14
                can.addQuadCurve(to: pt(x0 - 14, by), control: pt(x0 - 7, by - 6))
            }
            can.closeSubpath()
            u.blob(can, col)
            u.ink(Sh.seg(cx, by - 22, cx, by - 28), 2)
        case .iceCream:
            u.blob(Sh.poly([pt(p.x - 4.5, p.y - 4), pt(p.x + 4.5, p.y - 4), pt(p.x, p.y + 9)]), Pal.cone, 1.6)
            u.blob(Sh.circle(p.x, p.y - 8, 5.5), Pal.pink, 1.6)
            u.blob(Sh.circle(p.x + 1, p.y - 15, 4.2), Pal.cream, 1.6)
        case .flag(let col):
            u.ink(Sh.seg(p.x, p.y + 6, p.x, p.y - 64), 2.2)
            let w = CGFloat(sin(t * 4)) * 3
            var f = Path()
            f.move(to: pt(p.x, p.y - 64))
            f.addQuadCurve(to: pt(p.x + 24, p.y - 56 + w), control: pt(p.x + 12, p.y - 68 + w))
            f.addQuadCurve(to: pt(p.x, p.y - 46), control: pt(p.x + 12, p.y - 46 - w))
            f.closeSubpath()
            u.blob(f, col, 1.8)
        case .book:
            u.blob(Sh.rect(p.x - 14, p.y - 8, 16, 12, 1.5), Pal.red, 1.6)
            u.ink(Sh.seg(p.x - 6, p.y - 8, p.x - 6, p.y + 4), 1.2)
        case .lantern:
            u.ink(Sh.seg(p.x, p.y, p.x, p.y + 8), 1.3)
            u.blob(Sh.rect(p.x - 4.5, p.y + 8, 9, 11, 2), Pal.yellow, 1.6)
        }
    }

    /// 침낭 속 잠꾸러기 (Zzz)
    static func sleeper(_ bag: Color) -> Figure {
        Figure(52, 30) { ctx, t in
            ctx.blob(Sh.rect(-14, -17, 40, 16, 7), bag)
            ctx.ink(Sh.seg(-2, -16, -2, -2), 1.4)
            ctx.blob(Sh.circle(-17, -11, 9), Pal.skins[1])
            ctx.blob(Sh.poly([pt(-26, -13), pt(-9, -16), pt(-30, -25)]), Pal.c("#6a7bd1"), 1.8)
            ctx.blob(Sh.circle(-31, -25, 3), .white, 1.4)
            ctx.ink(Sh.curve(-22, -10, -20.5, -8.5, -19, -10), 1.4)
            ctx.ink(Sh.curve(-15, -10, -13.5, -8.5, -12, -10), 1.4)
            for i in 0..<3 {
                let k = CGFloat((t * 0.5 + Double(i) / 3).truncatingRemainder(dividingBy: 1))
                let x: CGFloat = -8 + k * 16
                let y: CGFloat = -24 - k * 30
                let s: CGFloat = 3.5 + k * 3.5
                var z = Path()
                z.move(to: pt(x, y))
                z.addLine(to: pt(x + s, y))
                z.addLine(to: pt(x, y + s))
                z.addLine(to: pt(x + s, y + s))
                ctx.ink(z, 1.6, Color.seekInk.opacity(Double(1 - k)))
            }
        }
    }

    /// 썰매 + 탄 것 (아이 또는 강아지)
    static func sled(_ color: Color, rider: Figure, riderScale: CGFloat = 0.7) -> Figure {
        Figure(70, 60) { ctx, t in
            var run = Path()
            run.move(to: pt(-34, -2))
            run.addLine(to: pt(26, -2))
            run.addQuadCurve(to: pt(34, -14), control: pt(36, -2))
            ctx.ink(run, 3)
            ctx.ink(Sh.seg(-22, -2, -22, -9), 2.2)
            ctx.ink(Sh.seg(14, -2, 14, -9), 2.2)
            rider.art(ctx.moved(-4, -8, scale: riderScale), t)
            ctx.blob(Sh.rect(-32, -16, 58, 8, 3), color)
        }
    }

    // MARK: 동물

    static func cat(_ col: Color, crown: Bool = false, scarf: Color? = nil) -> Figure {
        Figure(46, crown ? 50 : 44) { ctx, t in
            let tail = CGFloat(sin(t * 2.2)) * 6
            ctx.limb(Sh.curve(-13, -12, -26, -18, -22 + tail, -34), col, 4)
            ctx.blob(Sh.oval(-8, -2, 4, 3), col, 1.6)
            ctx.blob(Sh.oval(7, -2, 4, 3), col, 1.6)
            ctx.blob(Sh.oval(0, -11, 15, 10), col)
            ctx.blob(Sh.poly([pt(5, -30), pt(6, -40), pt(11, -33)]), col, 2)
            ctx.blob(Sh.poly([pt(14, -33), pt(19, -40), pt(20, -30)]), col, 2)
            ctx.blob(Sh.circle(12.5, -26, 9), col)
            ctx.paint(Sh.circle(9, -27, 1.5), .seekInk)
            ctx.paint(Sh.circle(16, -27, 1.5), .seekInk)
            ctx.paint(Sh.circle(12.5, -23.5, 1.4), Pal.pink)
            ctx.ink(Sh.seg(4, -23, -2, -24), 1)
            ctx.ink(Sh.seg(21, -23, 27, -24), 1)
            if let s = scarf {
                ctx.blob(Sh.rect(5, -19, 15, 4, 2), s, 1.6)
            }
            if crown {
                ctx.blob(Sh.poly([pt(7, -33), pt(6, -43), pt(10, -39), pt(12.5, -46), pt(15, -39), pt(19, -43), pt(18, -33)]), Pal.yellow, 1.8)
            }
        }
    }

    static func dog(_ col: Color, ear: Color, scarf: Color? = nil) -> Figure {
        Figure(48, 42) { ctx, t in
            let wag = CGFloat(sin(t * 10)) * 5
            ctx.limb(Sh.curve(-14, -14, -20, -18, -21 + wag, -26), col, 3.5)
            for x in [-10, -4, 5, 11] as [CGFloat] {
                ctx.blob(Sh.rect(x - 2.5, -10, 5, 10, 2), col, 1.6)
            }
            ctx.blob(Sh.oval(0, -14, 16, 9), col)
            ctx.blob(Sh.circle(13, -26, 9.5), col)
            ctx.blob(Sh.oval(5.5, -25, 3.5, 7), ear, 1.8)
            ctx.blob(Sh.oval(20.5, -25, 3.5, 7), ear, 1.8)
            ctx.blob(Sh.oval(13, -21.5, 5, 3.6), Pal.cream, 1.4)
            ctx.paint(Sh.circle(13, -23, 1.8), .seekInk)
            ctx.paint(Sh.circle(10, -28, 1.5), .seekInk)
            ctx.paint(Sh.circle(16, -28, 1.5), .seekInk)
            if let s = scarf {
                ctx.blob(Sh.rect(5, -18, 16, 4, 2), s, 1.6)
            }
        }
    }

    static func rabbit(_ col: Color) -> Figure {
        Figure(30, 52) { ctx, _ in
            ctx.blob(Sh.circle(-10, -11, 4), .white, 1.6)
            ctx.blob(Sh.oval(0, -11, 11, 10), col)
            ctx.blob(Sh.oval(-4, -40, 3.5, 10), col, 2)
            ctx.blob(Sh.oval(4, -40, 3.5, 10), col, 2)
            ctx.paint(Sh.oval(-4, -40, 1.5, 6), Pal.pink.opacity(0.8))
            ctx.paint(Sh.oval(4, -40, 1.5, 6), Pal.pink.opacity(0.8))
            ctx.blob(Sh.circle(0, -27, 8), col)
            ctx.paint(Sh.circle(-3, -28, 1.4), .seekInk)
            ctx.paint(Sh.circle(3, -28, 1.4), .seekInk)
            ctx.paint(Sh.circle(0, -25, 1.3), Pal.pink)
        }
    }

    static func duck(_ col: Color) -> Figure {
        Figure(38, 30) { ctx, _ in
            ctx.blob(Sh.poly([pt(-12, -12), pt(-19, -16), pt(-14, -6)]), col, 2)
            ctx.blob(Sh.oval(0, -9, 14, 8), col)
            ctx.ink(Sh.curve(-6, -10, 0, -4, 6, -9), 1.4)
            ctx.blob(Sh.circle(9, -20, 6.5), col)
            ctx.blob(Sh.poly([pt(14, -21.5), pt(21, -19.5), pt(14, -17)]), Pal.orange, 1.6)
            ctx.paint(Sh.circle(10, -21.5, 1.4), .seekInk)
        }
    }

    static func bird(_ col: Color, flying: Bool) -> Figure {
        Figure(28, 22) { ctx, t in
            let flap = flying ? CGFloat(sin(t * 12)) : 0
            if flying {
                ctx.blob(Sh.poly([pt(-4, -8), pt(-10, -8 - 10 * flap), pt(4, -8)]), col, 1.6)
            }
            ctx.blob(Sh.poly([pt(-8, -8), pt(-14, -11), pt(-13, -5)]), col, 1.6)
            ctx.blob(Sh.oval(0, -7, 8.5, 6), col, 2)
            ctx.blob(Sh.circle(6, -12, 4.5), col, 2)
            ctx.blob(Sh.poly([pt(10, -13), pt(14, -11.5), pt(10, -10)]), Pal.orange, 1.2)
            ctx.paint(Sh.circle(7, -13, 1.1), .seekInk)
            if !flying {
                ctx.ink(Sh.curve(-5, -7, 0, -3, 4, -7), 1.2)
                ctx.ink(Sh.seg(-1, -1, -1, 1), 1.2)
                ctx.ink(Sh.seg(2, -1, 2, 1), 1.2)
            }
        }
    }

    static func bear(_ col: Color, snout: Color = Pal.cream) -> Figure {
        Figure(56, 66) { ctx, _ in
            ctx.blob(Sh.oval(-11, -4, 8, 5), col)
            ctx.blob(Sh.oval(11, -4, 8, 5), col)
            ctx.blob(Sh.oval(0, -22, 19, 20), col)
            ctx.blob(Sh.oval(0, -19, 11, 12), snout, 1.6)
            ctx.blob(Sh.circle(-11, -60, 5.5), col)
            ctx.blob(Sh.circle(11, -60, 5.5), col)
            ctx.blob(Sh.circle(0, -48, 15), col)
            ctx.blob(Sh.oval(0, -43, 7, 5), snout, 1.6)
            ctx.paint(Sh.oval(0, -45.5, 2.6, 1.8), .seekInk)
            ctx.paint(Sh.circle(-5.5, -51, 1.7), .seekInk)
            ctx.paint(Sh.circle(5.5, -51, 1.7), .seekInk)
            ctx.blob(Sh.circle(-17, -28, 5), col, 2)
            ctx.blob(Sh.circle(17, -28, 5), col, 2)
        }
    }

    /// 호숫가에서 낚시하는 곰
    static func fishingBear() -> Figure {
        let b = bear(Pal.c("#9b6a43"))
        return Figure(60, 70) { ctx, t in
            let s = CGFloat(sin(t * 1.5)) * 2
            ctx.ink(Sh.seg(14, -30, 66, -78), 3, Pal.woodDark)
            ctx.ink(Sh.curve(66, -78, 72 + s, -40, 78 + s, 4), 1.2)
            b.art(ctx, t)
            ctx.blob(Sh.circle(78 + s, 4, 3.5), Pal.red, 1.4)
        }
    }

    static func frog() -> Figure {
        Figure(30, 24) { ctx, _ in
            let g = Pal.c("#6cbf4f")
            ctx.blob(Sh.circle(-6, -16, 4.6), g, 2)
            ctx.blob(Sh.circle(6, -16, 4.6), g, 2)
            ctx.blob(Sh.oval(0, -8, 13, 8), g)
            ctx.paint(Sh.circle(-6, -17, 2), .white)
            ctx.paint(Sh.circle(6, -17, 2), .white)
            ctx.paint(Sh.circle(-6, -17, 1.1), .seekInk)
            ctx.paint(Sh.circle(6, -17, 1.1), .seekInk)
            ctx.ink(Sh.smile(0, -8, 5), 1.4)
        }
    }

    static func mouse() -> Figure {
        Figure(28, 18) { ctx, t in
            let c = Pal.c("#b8b0aa")
            let s = CGFloat(sin(t * 3)) * 3
            ctx.ink(Sh.curve(-9, -5, -16, -2 + s, -20, -8), 1.6)
            ctx.blob(Sh.oval(0, -6, 10, 6), c, 2)
            ctx.blob(Sh.circle(5, -13, 4), c, 1.6)
            ctx.paint(Sh.circle(5, -13, 2), Pal.pink)
            ctx.blob(Sh.circle(8, -7, 1.5), Pal.pink, 1)
            ctx.paint(Sh.circle(5, -7, 1.1), .seekInk)
        }
    }

    static func snail() -> Figure {
        Figure(30, 22) { ctx, _ in
            ctx.blob(Sh.rect(-12, -6, 26, 6, 3), Pal.c("#e8cfa6"), 1.8)
            ctx.ink(Sh.seg(10, -6, 12, -14), 1.3)
            ctx.ink(Sh.seg(13, -6, 16, -13), 1.3)
            ctx.blob(Sh.circle(-1, -11, 9), Pal.c("#d68a4c"))
            var sp = Path()
            sp.move(to: pt(-1, -11))
            sp.addQuadCurve(to: pt(3, -13), control: pt(2, -9))
            sp.addQuadCurve(to: pt(-1, -17), control: pt(4, -17))
            sp.addQuadCurve(to: pt(-6, -11), control: pt(-6, -16))
            ctx.ink(sp, 1.4)
        }
    }

    static func penguin(scarf: Color? = nil) -> Figure {
        Figure(32, 46) { ctx, t in
            let c = ctx.rotated(sin(t * 5) * 0.09)
            c.blob(Sh.oval(-6, -2, 5, 2.5), Pal.orange, 1.4)
            c.blob(Sh.oval(6, -2, 5, 2.5), Pal.orange, 1.4)
            c.blob(Sh.oval(0, -21, 13, 19), Pal.c("#33373d"))
            c.paint(Sh.oval(0, -18, 8.5, 14), .white)
            c.paint(Sh.circle(-4, -30, 1.6), .white)
            c.paint(Sh.circle(-4, -30, 1), .seekInk)
            c.paint(Sh.circle(4, -30, 1.6), .white)
            c.paint(Sh.circle(4, -30, 1), .seekInk)
            c.blob(Sh.poly([pt(-3, -27), pt(3, -27), pt(0, -23)]), Pal.orange, 1.2)
            if let s = scarf {
                c.blob(Sh.rect(-10, -24, 20, 4, 2), s, 1.6)
            }
        }
    }

    static func reindeer(redNose: Bool) -> Figure {
        Figure(72, 76) { ctx, t in
            let body = Pal.c("#a5744b")
            for x in [-16, -8, 10, 17] as [CGFloat] {
                ctx.limb(Sh.seg(x, -26, x, -3), body, 3.5)
            }
            ctx.blob(Sh.circle(-24, -36, 4), .white, 1.6)
            ctx.blob(Sh.oval(0, -32, 24, 12), body)
            ctx.limb(Sh.seg(16, -38, 22, -52), body, 7)
            let a = Pal.woodDark
            ctx.ink(Sh.seg(19, -58, 14, -74), 2.4, a)
            ctx.ink(Sh.seg(16, -66, 9, -70), 2.4, a)
            ctx.ink(Sh.seg(25, -58, 30, -74), 2.4, a)
            ctx.ink(Sh.seg(28, -66, 35, -70), 2.4, a)
            ctx.blob(Sh.oval(16, -55, 3, 5), body, 1.6)
            ctx.blob(Sh.oval(24, -52, 9, 8), body)
            ctx.paint(Sh.circle(23, -55, 1.5), .seekInk)
            let blink = redNose ? 0.75 + 0.25 * sin(t * 5) : 1
            ctx.blob(Sh.circle(32, -50, redNose ? 4.2 : 3), redNose ? Pal.red.opacity(blink) : Pal.dark, 1.6)
        }
    }

    static func snowman(hat: Bool, scarf: Color) -> Figure {
        Figure(50, hat ? 96 : 80) { ctx, _ in
            ctx.ink(Sh.seg(-16, -44, -32, -56), 2.4, Pal.woodDark)
            ctx.ink(Sh.seg(16, -44, 32, -58), 2.4, Pal.woodDark)
            ctx.blob(Sh.circle(0, -20, 20), .white)
            ctx.blob(Sh.circle(0, -52, 14), .white)
            ctx.paint(Sh.circle(0, -26, 1.8), .seekInk)
            ctx.paint(Sh.circle(0, -16, 1.8), .seekInk)
            ctx.paint(Sh.circle(-5, -55, 1.8), .seekInk)
            ctx.paint(Sh.circle(5, -55, 1.8), .seekInk)
            ctx.blob(Sh.poly([pt(-1, -51), pt(-1, -47), pt(10, -48)]), Pal.orange, 1.2)
            ctx.blob(Sh.rect(-13, -41, 26, 5, 2.5), scarf, 1.8)
            ctx.blob(Sh.rect(5, -39, 5, 13, 2), scarf, 1.8)
            if hat {
                ctx.blob(Sh.rect(-9, -86, 18, 22, 2), Pal.dark)
                ctx.paint(Sh.rect(-9, -70, 18, 4), Pal.red)
                ctx.blob(Sh.rect(-15, -66, 30, 4.5, 2), Pal.dark, 1.8)
            }
        }
    }

    // MARK: 나무·풀·돌

    static func tree(_ r: CGFloat, _ leaf: Color, fruit: Color? = nil) -> Figure {
        Figure(r * 2.2, r * 2.4) { ctx, _ in
            ctx.blob(Sh.rect(-r * 0.14, -r * 0.95, r * 0.28, r * 0.95, 2), Pal.trunk)
            let crown = [Sh.circle(0, -r * 1.55, r * 0.75),
                         Sh.circle(-r * 0.55, -r * 1.15, r * 0.6),
                         Sh.circle(r * 0.55, -r * 1.15, r * 0.6),
                         Sh.circle(0, -r * 1.05, r * 0.6)]
            ctx.merged(crown, leaf)
            ctx.ink(Sh.curve(-r * 0.3, -r * 1.5, -r * 0.2, -r * 1.62, -r * 0.05, -r * 1.6), 1.6)
            ctx.ink(Sh.curve(r * 0.25, -r * 1.15, r * 0.35, -r * 1.25, r * 0.48, -r * 1.2), 1.6)
            if let f = fruit {
                ctx.blob(Sh.circle(-r * 0.5, -r * 1.2, 4), f, 1.4)
                ctx.blob(Sh.circle(r * 0.35, -r * 1.55, 4), f, 1.4)
                ctx.blob(Sh.circle(r * 0.6, -r * 1.0, 4), f, 1.4)
            }
        }
    }

    static func pine(_ h: CGFloat, _ col: Color, snow: Bool = false) -> Figure {
        let w = h * 0.55
        return Figure(w, h) { ctx, _ in
            ctx.blob(Sh.rect(-w * 0.08, -h * 0.2, w * 0.16, h * 0.2, 2), Pal.trunk)
            var tiers: [Path] = []
            for i in 0..<3 {
                let k = CGFloat(i)
                let base = -h * 0.16 - k * h * 0.24
                let half = w * (0.5 - k * 0.11)
                let top = base - h * 0.38
                tiers.append(Sh.poly([pt(-half, base), pt(0, top), pt(half, base)]))
            }
            ctx.merged(tiers, col)
            if snow {
                for i in 0..<3 {
                    let k = CGFloat(i)
                    let base = -h * 0.16 - k * h * 0.24
                    let top = base - h * 0.38
                    let sw = w * (0.18 - k * 0.025)
                    let sy = top + h * 0.13
                    ctx.blob(Sh.poly([pt(-sw, sy), pt(0, top), pt(sw, sy), pt(sw * 0.4, sy - 3), pt(0, sy + 2), pt(-sw * 0.4, sy - 3)]), .white, 1.6)
                }
            }
        }
    }

    /// 크리스마스 트리 (반짝이는 장식)
    static func xmasTree() -> Figure {
        let base = pine(240, Pal.pineGreen, snow: true)
        return Figure(140, 270) { ctx, t in
            base.art(ctx, t)
            let balls: [(CGFloat, CGFloat, Color)] = [(-30, -60, Pal.red), (28, -70, Pal.yellow), (-12, -110, Pal.blue),
                                                       (20, -125, Pal.red), (-22, -150, Pal.yellow), (8, -175, Pal.pink),
                                                       (-40, -42, Pal.blue), (42, -45, Pal.pink), (0, -85, Pal.orange)]
            for (i, b) in balls.enumerated() {
                let on = sin(t * 3 + Double(i)) > -0.3
                ctx.blob(Sh.circle(b.0, b.1, 5), on ? b.2 : b.2.opacity(0.5), 1.4)
            }
            ctx.blob(Sh.star(0, -238, 16, 7), Pal.yellow, 2)
        }
    }

    static func bush(_ w: CGFloat, _ col: Color, berries: Color? = nil) -> Figure {
        Figure(w, w * 0.8) { ctx, _ in
            let parts = [Sh.circle(-w * 0.28, -w * 0.25, w * 0.26),
                         Sh.circle(w * 0.28, -w * 0.25, w * 0.26),
                         Sh.circle(0, -w * 0.42, w * 0.33),
                         Sh.rect(-w * 0.5, -w * 0.22, w, w * 0.22, w * 0.1)]
            ctx.merged(parts, col)
            ctx.ink(Sh.curve(-w * 0.12, -w * 0.5, -w * 0.05, -w * 0.58, w * 0.06, -w * 0.55), 1.5)
            ctx.ink(Sh.curve(-w * 0.38, -w * 0.25, -w * 0.32, -w * 0.32, -w * 0.22, -w * 0.3), 1.5)
            ctx.ink(Sh.curve(w * 0.2, -w * 0.28, w * 0.27, -w * 0.35, w * 0.36, -w * 0.32), 1.5)
            if let b = berries {
                ctx.blob(Sh.circle(-w * 0.2, -w * 0.38, 3), b, 1.2)
                ctx.blob(Sh.circle(w * 0.15, -w * 0.18, 3), b, 1.2)
                ctx.blob(Sh.circle(w * 0.33, -w * 0.4, 3), b, 1.2)
            }
        }
    }

    static func snowPile(_ w: CGFloat) -> Figure {
        Figure(w, w * 0.6) { ctx, _ in
            let parts = [Sh.oval(-w * 0.22, -w * 0.18, w * 0.3, w * 0.2),
                         Sh.oval(w * 0.22, -w * 0.16, w * 0.3, w * 0.18),
                         Sh.oval(0, -w * 0.3, w * 0.3, w * 0.28),
                         Sh.rect(-w * 0.5, -w * 0.12, w, w * 0.12, w * 0.06)]
            ctx.merged(parts, .white)
            ctx.ink(Sh.curve(-w * 0.15, -w * 0.38, -w * 0.05, -w * 0.46, w * 0.08, -w * 0.43), 1.5, Pal.snowShade)
            ctx.paint(Sh.oval(w * 0.1, -w * 0.08, w * 0.3, w * 0.05), Pal.snowShade)
        }
    }

    static func rock(_ w: CGFloat) -> Figure {
        Figure(w, w * 0.6) { ctx, _ in
            ctx.blob(Sh.poly([pt(-w * 0.5, 0), pt(-w * 0.42, -w * 0.32), pt(-w * 0.1, -w * 0.55), pt(w * 0.3, -w * 0.45),
                              pt(w * 0.5, -w * 0.1), pt(w * 0.45, 0)]), Pal.stone)
            ctx.ink(Sh.curve(-w * 0.1, -w * 0.35, 0, -w * 0.2, w * 0.15, -w * 0.25), 1.4)
        }
    }

    static func flowers(_ cols: [Color]) -> Figure {
        Figure(34, 24) { ctx, t in
            let s = CGFloat(sin(t * 1.5)) * 1.5
            let spots: [(CGFloat, CGFloat)] = [(-10, -14), (0, -20), (11, -13)]
            for (i, p) in spots.enumerated() {
                ctx.ink(Sh.seg(p.0 * 0.6, 0, p.0 + s, p.1), 1.6, Pal.leafDark)
                let c = cols[i % cols.count]
                for k in 0..<5 {
                    let a = Double(k) * 2 * Double.pi / 5
                    ctx.blob(Sh.circle(p.0 + s + 3.6 * CGFloat(cos(a)), p.1 + 3.6 * CGFloat(sin(a)), 2.6), c, 1)
                }
                ctx.paint(Sh.circle(p.0 + s, p.1, 2), Pal.yellow)
            }
        }
    }

    static func mushroom(_ cap: Color, dots: Bool) -> Figure {
        Figure(30, 30) { ctx, _ in
            ctx.blob(Sh.rect(-5, -15, 10, 15, 3), Pal.cream)
            ctx.blob(Sh.dome(0, -12, 15, 14), cap)
            if dots {
                ctx.paint(Sh.circle(-7, -18, 2.6), .white)
                ctx.paint(Sh.circle(2, -23, 3), .white)
                ctx.paint(Sh.circle(8, -16, 2.2), .white)
            }
        }
    }

    static func log(_ w: CGFloat) -> Figure {
        Figure(w, 22) { ctx, _ in
            ctx.blob(Sh.rect(-w / 2, -20, w, 18, 9), Pal.wood)
            ctx.ink(Sh.seg(-w * 0.2, -14, w * 0.15, -14), 1.3)
            ctx.ink(Sh.seg(-w * 0.05, -8, w * 0.3, -8), 1.3)
            ctx.blob(Sh.oval(w / 2 - 6, -11, 6, 9), Pal.cream, 2)
            ctx.ink(Sh.oval(w / 2 - 6, -11, 2.5, 4), 1.2)
        }
    }

    static func lilypad() -> Figure {
        Figure(34, 12) { ctx, _ in
            var p = Path()
            p.addArc(center: pt(0, -5), radius: 15, startAngle: .degrees(20), endAngle: .degrees(340), clockwise: false)
            p.addLine(to: pt(0, -5))
            p.closeSubpath()
            var c = ctx
            c.scaleBy(x: 1, y: 0.45)
            c.translateBy(x: 0, y: -6)
            c.blob(p, Pal.c("#74b85c"), 2.4)
        }
    }

    // MARK: 집·물건

    static func campfire() -> Figure {
        Figure(48, 50) { ctx, t in
            for i in 0..<7 {
                let a = Double(i) / 7 * 2 * Double.pi
                ctx.blob(Sh.oval(20 * CGFloat(cos(a)), -6 + 7 * CGFloat(sin(a)), 5, 3.5), Pal.stone, 1.5)
            }
            ctx.limb(Sh.seg(-14, -4, 14, -10), Pal.woodDark, 5)
            ctx.limb(Sh.seg(-14, -10, 14, -4), Pal.woodDark, 5)
            let f = 0.85 + 0.15 * CGFloat(sin(t * 13))
            let g = 0.9 + 0.1 * CGFloat(sin(t * 17 + 1))
            var fl = Path()
            fl.move(to: pt(-11, -9))
            fl.addQuadCurve(to: pt(0, -9 - 36 * f), control: pt(-12, -28 * f))
            fl.addQuadCurve(to: pt(11, -9), control: pt(12, -28 * f))
            fl.closeSubpath()
            ctx.blob(fl, Pal.orange, 2)
            var inner = Path()
            inner.move(to: pt(-5, -9))
            inner.addQuadCurve(to: pt(0, -9 - 20 * g), control: pt(-6, -18 * g))
            inner.addQuadCurve(to: pt(5, -9), control: pt(6, -18 * g))
            inner.closeSubpath()
            ctx.paint(inner, Pal.yellow)
        }
    }

    /// 텐트 (open: 입구가 열린 모습의 뒤쪽)
    static func tentBody(_ col: Color, open: Bool) -> Art {
        { ctx, _ in
            ctx.blob(Sh.poly([pt(-48, 0), pt(0, -66), pt(48, 0)]), col)
            ctx.ink(Sh.seg(0, -66, -6, -76), 2.2)
            if open {
                ctx.blob(Sh.poly([pt(-21, 0), pt(0, -50), pt(21, 0)]), Pal.interior, 2)
            } else {
                ctx.ink(Sh.seg(0, -66, 0, 0), 2)
                ctx.ink(Sh.curve(0, -30, -6, -26, -4, -20), 1.6)
                ctx.ink(Sh.curve(0, -30, 6, -26, 4, -20), 1.6)
            }
        }
    }

    static func tentFlaps(_ col: Color) -> Art {
        { ctx, _ in
            ctx.blob(Sh.poly([pt(-21, 0), pt(-30, -10), pt(-11, -24)]), col, 2)
            ctx.blob(Sh.poly([pt(21, 0), pt(30, -10), pt(11, -24)]), col, 2)
        }
    }

    struct HouseStyle {
        var wall: Color
        var roof: Color
        var door: Color
        var logs = false
        var snowRoof = false
    }

    static let doorW: CGFloat = 38
    static let doorH: CGFloat = 58

    static func house(_ w: CGFloat, _ h: CGFloat, _ s: HouseStyle) -> Figure {
        let roofH = h * 0.5
        return Figure(w + 24, h + roofH + 10) { ctx, _ in
            // 굴뚝
            ctx.blob(Sh.rect(w * 0.22, -h - roofH * 0.95, 20, roofH * 0.7), Pal.c("#b0644e"))
            // 벽
            ctx.blob(Sh.rect(-w / 2, -h, w, h), s.wall)
            if s.logs {
                var y = -h + 16
                while y < -4 {
                    ctx.ink(Sh.seg(-w / 2 + 2, y, w / 2 - 2, y), 1.3, Color.seekInk.opacity(0.5))
                    y += 16
                }
            }
            // 지붕
            let roof = Sh.poly([pt(-w / 2 - 14, -h + 2), pt(0, -h - roofH), pt(w / 2 + 14, -h + 2)])
            ctx.blob(roof, s.roof)
            if s.snowRoof {
                ctx.blob(Sh.poly([pt(-w / 2 - 16, -h + 2), pt(-w / 2 - 8, -h - 10), pt(0, -h - roofH - 6),
                                  pt(w / 2 + 8, -h - 10), pt(w / 2 + 16, -h + 2), pt(w * 0.3, -h - 4),
                                  pt(w * 0.1, -h + 4), pt(-w * 0.15, -h - 4), pt(-w * 0.35, -h + 4)]), .white, 2)
            }
            // 창문
            for sx in [-1, 1] as [CGFloat] {
                let wx = sx * w * 0.3 - 17
                let wy = -h * 0.72
                ctx.blob(Sh.rect(wx, wy, 34, 30, 2), Pal.c("#cfe8f7"))
                ctx.ink(Sh.seg(wx + 17, wy, wx + 17, wy + 30), 1.6)
                ctx.ink(Sh.seg(wx, wy + 15, wx + 34, wy + 15), 1.6)
                ctx.blob(Sh.rect(wx - 3, wy + 30, 40, 5, 2), s.wall, 1.6)
            }
            // 문
            doorPanel(s.door)(ctx, 0)
        }
    }

    static func doorPanel(_ col: Color) -> Art {
        { ctx, _ in
            let w = doorW
            let h = doorH
            ctx.blob(Sh.rect(-w / 2, -h, w, h, 3), col)
            ctx.ink(Sh.rect(-w / 2 + 6, -h + 6, w - 12, h * 0.38, 2), 1.4)
            ctx.ink(Sh.rect(-w / 2 + 6, -h * 0.48, w - 12, h * 0.38, 2), 1.4)
            ctx.blob(Sh.circle(w / 2 - 7, -h * 0.5, 2.6), Pal.yellow, 1.4)
        }
    }

    static func doorway() -> Art {
        { ctx, _ in
            ctx.blob(Sh.rect(-doorW / 2, -doorH, doorW, doorH, 3), Pal.interior)
        }
    }

    static func doorOpen(_ col: Color) -> Art {
        { ctx, _ in
            let w = doorW
            let h = doorH
            ctx.blob(Sh.poly([pt(-w / 2, -h), pt(-w / 2 - 15, -h - 5), pt(-w / 2 - 15, 4), pt(-w / 2, 0)]), col, 2)
            ctx.blob(Sh.circle(-w / 2 - 11, -h * 0.5, 2), Pal.yellow, 1.2)
        }
    }

    static func lamp() -> Figure {
        Figure(24, 96) { ctx, _ in
            ctx.blob(Sh.rect(-6, -6, 12, 6, 2), Pal.dark, 1.8)
            ctx.ink(Sh.seg(0, -6, 0, -78), 4, Pal.dark)
            ctx.blob(Sh.poly([pt(-10, -78), pt(10, -78), pt(6, -92), pt(-6, -92)]), Pal.c("#fff1b0"), 2)
            ctx.blob(Sh.rect(-12, -97, 24, 5, 2), Pal.dark, 1.6)
        }
    }

    static func bench() -> Figure {
        Figure(70, 40) { ctx, _ in
            ctx.blob(Sh.rect(-34, -40, 68, 6, 2), Pal.wood, 2)
            ctx.blob(Sh.rect(-34, -32, 68, 6, 2), Pal.wood, 2)
            ctx.ink(Sh.seg(-28, -20, -28, 0), 3, Pal.dark)
            ctx.ink(Sh.seg(28, -20, 28, 0), 3, Pal.dark)
            ctx.blob(Sh.rect(-36, -22, 72, 7, 2), Pal.wood, 2)
        }
    }

    static func car(_ col: Color) -> Figure {
        Figure(86, 44) { ctx, t in
            let b = CGFloat(sin(t * 14)) * 0.6
            let c = ctx.moved(0, b)
            c.blob(Sh.poly([pt(-24, -24), pt(-15, -39), pt(16, -39), pt(26, -24)]), col)
            c.blob(Sh.poly([pt(-19, -25), pt(-13, -35), pt(-1, -35), pt(-1, -25)]), Pal.c("#d8eefa"), 1.6)
            c.blob(Sh.poly([pt(3, -25), pt(3, -35), pt(14, -35), pt(21, -25)]), Pal.c("#d8eefa"), 1.6)
            c.blob(Sh.rect(-42, -26, 84, 18, 7), col)
            c.blob(Sh.circle(38, -19, 3), Pal.yellow, 1.4)
            c.ink(Sh.seg(0, -24, 0, -10), 1.4)
            ctx.blob(Sh.circle(-24, -7, 7.5), Pal.dark)
            ctx.blob(Sh.circle(24, -7, 7.5), Pal.dark)
            ctx.paint(Sh.circle(-24, -7, 3), Pal.grey)
            ctx.paint(Sh.circle(24, -7, 3), Pal.grey)
        }
    }

    static func stall(_ awning: Color, goods: [Color]) -> Figure {
        Figure(124, 104) { ctx, _ in
            ctx.ink(Sh.seg(-54, -38, -54, -88), 3.4, Pal.woodDark)
            ctx.ink(Sh.seg(54, -38, 54, -88), 3.4, Pal.woodDark)
            var stripes: [Path] = []
            let n = 6
            for i in 0..<n {
                let x0 = -62 + CGFloat(i) * 124 / CGFloat(n)
                let x1 = x0 + 124 / CGFloat(n)
                var p = Path()
                p.move(to: pt(x0 + 6, -104))
                p.addLine(to: pt(x1 + 6, -104))
                p.addLine(to: pt(x1, -84))
                p.addQuadCurve(to: pt(x0, -84), control: pt((x0 + x1) / 2, -74))
                p.closeSubpath()
                stripes.append(p)
            }
            for (i, p) in stripes.enumerated() {
                ctx.blob(p, i % 2 == 0 ? awning : .white, 2)
            }
            for i in 0..<9 {
                let x = -44 + CGFloat(i) * 11
                ctx.blob(Sh.circle(x, -44, 6), goods[i % goods.count], 1.5)
            }
            ctx.blob(Sh.rect(-58, -40, 116, 40, 3), Pal.wood)
            ctx.ink(Sh.seg(-58, -28, 58, -28), 1.4)
        }
    }

    static func fountain() -> Figure {
        Figure(170, 110) { ctx, t in
            ctx.blob(Sh.oval(0, -18, 80, 22), Pal.stone)
            ctx.blob(Sh.oval(0, -22, 70, 16), Pal.water, 2)
            ctx.blob(Sh.rect(-9, -78, 18, 58, 3), Pal.stone)
            ctx.blob(Sh.oval(0, -78, 26, 7), Pal.stone)
            for i in 0..<6 {
                let k = CGFloat((t * 1.2 + Double(i) / 6).truncatingRemainder(dividingBy: 1))
                let side: CGFloat = i % 2 == 0 ? -1 : 1
                let x = side * (8 + 46 * k)
                let y = -80 - 26 * sin(k * .pi) + 50 * k * k
                ctx.paint(Sh.circle(x, y, 3.2 - 1.5 * k), Pal.waterDark)
            }
            ctx.ink(Sh.curve(-40, -24, -30, -27, -20, -24), 1.4, Pal.waterDark)
            ctx.ink(Sh.curve(20, -20, 30, -23, 40, -20), 1.4, Pal.waterDark)
        }
    }

    static func boat(_ sail: Color) -> Figure {
        let rower = person(look { $0.top = Pal.c("#4cb07a"); $0.hat = .cap(Pal.c("#3f8fd2")) })
        return Figure(80, 90) { ctx, t in
            rower.art(ctx.moved(-8, -8, scale: 0.7), t)
            ctx.ink(Sh.seg(12, -10, 12, -84), 2.6, Pal.woodDark)
            ctx.blob(Sh.poly([pt(14, -82), pt(14, -22), pt(40, -22)]), sail, 2)
            ctx.blob(Sh.poly([pt(-38, -16), pt(38, -16), pt(28, 0), pt(-28, 0)]), Pal.wood)
        }
    }

    static func cabin(_ w: CGFloat, _ h: CGFloat) -> Figure {
        house(w, h, HouseStyle(wall: Pal.c("#b98458"), roof: Pal.c("#7a4e33"), door: Pal.c("#8d5f3c"), logs: true, snowRoof: true))
    }

    static func igloo(open: Bool) -> Art {
        { ctx, _ in
            ctx.blob(Sh.dome(0, 0, 60, 52), .white)
            ctx.ink(Sh.curve(-55, -22, 0, -34, 55, -22), 1.3, Pal.snowShade)
            ctx.ink(Sh.curve(-40, -44, 0, -56, 40, -44), 1.3, Pal.snowShade)
            ctx.ink(Sh.seg(-30, -22, -32, -40), 1.3, Pal.snowShade)
            ctx.ink(Sh.seg(28, -22, 30, -40), 1.3, Pal.snowShade)
            ctx.blob(Sh.dome(0, 0, 24, 30), open ? Pal.interior : Pal.ice, 2.2)
            if !open {
                ctx.ink(Sh.seg(-22, -14, 22, -14), 1.3, Pal.snowShade)
                ctx.ink(Sh.seg(0, -28, 0, -14), 1.3, Pal.snowShade)
            }
        }
    }

    static func box(open: Bool) -> (back: Art, front: Art) {
        let tan = Pal.c("#d9a86c")
        let back: Art = { ctx, _ in
            if open {
                ctx.blob(Sh.rect(-23, -40, 46, 12, 1), Pal.c("#a8794a"), 2)
            }
        }
        let front: Art = { ctx, _ in
            if open {
                ctx.blob(Sh.poly([pt(-25, -30), pt(-40, -44), pt(-30, -50), pt(-15, -30)]), tan, 2)
                ctx.blob(Sh.poly([pt(25, -30), pt(40, -44), pt(30, -50), pt(15, -30)]), tan, 2)
                ctx.blob(Sh.rect(-25, -30, 50, 30, 1), tan)
            } else {
                ctx.blob(Sh.rect(-25, -36, 50, 36, 1), tan)
                ctx.ink(Sh.seg(0, -36, 0, -26), 1.6)
                ctx.paint(Sh.rect(-4, -36, 8, 10), Pal.c("#efd9b4"))
            }
            ctx.ink(Sh.seg(-18, -12, -8, -12), 1.4)
        }
        return (back, front)
    }

    static func gift(_ col: Color, open: Bool) -> (back: Art, front: Art) {
        let ribbon = Pal.yellow
        let back: Art = { ctx, _ in
            if open {
                ctx.blob(Sh.rect(-20, -32, 40, 8, 1), col.opacity(0.7), 2)
            }
        }
        let front: Art = { ctx, _ in
            ctx.blob(Sh.rect(-20, -28, 40, 28, 2), col)
            ctx.paint(Sh.rect(-3.5, -28, 7, 28), ribbon)
            ctx.ink(Sh.rect(-3.5, -28, 7, 28), 1.2)
            if open {
                var lid = ctx
                lid.translateBy(x: 30, y: -4)
                lid.rotate(by: .degrees(70))
                lid.blob(Sh.rect(-22, -8, 44, 9, 2), col)
            } else {
                ctx.blob(Sh.rect(-23, -36, 46, 10, 2), col)
                ctx.paint(Sh.rect(-3.5, -36, 7, 10), ribbon)
                ctx.blob(Sh.oval(-6, -40, 6, 4), ribbon, 1.4)
                ctx.blob(Sh.oval(6, -40, 6, 4), ribbon, 1.4)
            }
        }
        return (back, front)
    }

    /// 원숭이. bananas면 손에 노란 바나나가 있어요.
    static func monkey(bananas: Bool = false) -> Figure {
        Figure(bananas ? 58 : 48, bananas ? 64 : 52) { ctx, t in
            let tail = CGFloat(sin(t * 2.4)) * 7
            let fur = Pal.c("#8b5a2b")
            let face = Pal.c("#f3c48a")
            ctx.limb(Sh.curve(-14, -18, -32, -8, -24 + tail, -38), fur, 4)
            ctx.blob(Sh.oval(-8, -3, 4.2, 3), fur, 1.4)
            ctx.blob(Sh.oval(7, -3, 4.2, 3), fur, 1.4)
            ctx.blob(Sh.oval(-2, -16, 14, 12), fur)
            ctx.limb(Sh.seg(-10, -18, -18, -7), fur, 3.4)
            ctx.limb(Sh.seg(6, -20, 14, -32), fur, 3.4)
            ctx.blob(Sh.circle(2, -38, 4.4), fur, 1.5)
            ctx.blob(Sh.circle(17, -36, 4.4), fur, 1.5)
            ctx.blob(Sh.circle(9, -32, 9.2), fur)
            ctx.blob(Sh.circle(9, -30, 6.4), face, 1.6)
            ctx.paint(Sh.circle(7, -31.5, 1.35), .seekInk)
            ctx.paint(Sh.circle(12, -31.5, 1.35), .seekInk)
            ctx.ink(Sh.smile(9.5, -27, 2.2), 1.2)
            if bananas {
                ctx.limb(Sh.curve(14, -30, 24, -48, 18, -34), Pal.yellow, 4.2)
                ctx.limb(Sh.curve(14, -28, 28, -40, 22, -24), Pal.yellow, 4.2)
                ctx.limb(Sh.curve(13, -26, 22, -22, 26, -30), Pal.yellow, 3.6)
                ctx.blob(Sh.circle(16, -40, 2.2), Pal.c("#6aaa45"), 1.2)
            }
        }
    }

    static func snake() -> Figure {
        Figure(84, 28) { ctx, t in
            let w = CGFloat(sin(t * 3)) * 2.2
            let g = Pal.c("#67a84a")
            ctx.blob(Sh.oval(-26, -8, 15, 6.2), g)
            ctx.blob(Sh.oval(-4, -14 + w, 14, 5.6), g)
            ctx.blob(Sh.oval(16, -8 - w, 13, 5.6), g)
            ctx.blob(Sh.circle(34, -13, 8), g)
            ctx.paint(Sh.oval(-26, -7, 9, 2.4), Pal.c("#d7e7a1"))
            ctx.paint(Sh.oval(-4, -12 + w, 8, 2), Pal.c("#d7e7a1"))
            ctx.paint(Sh.circle(36, -15, 1.5), .seekInk)
            ctx.ink(Sh.seg(41, -12, 48, -9), 1.6, Pal.red)
            ctx.ink(Sh.seg(41, -12, 48, -15), 1.6, Pal.red)
        }
    }

    static func panda() -> Figure {
        Figure(52, 60) { ctx, _ in
            let b = Pal.c("#2c2c2c")
            ctx.blob(Sh.oval(-9, -4, 7, 4.5), b)
            ctx.blob(Sh.oval(9, -4, 7, 4.5), b)
            ctx.blob(Sh.oval(0, -20, 17, 16), .white)
            ctx.blob(Sh.circle(-14, -24, 5.5), b, 1.8)
            ctx.blob(Sh.circle(14, -24, 5.5), b, 1.8)
            ctx.blob(Sh.circle(-13, -52, 6.5), b)
            ctx.blob(Sh.circle(13, -52, 6.5), b)
            ctx.blob(Sh.circle(0, -44, 14), .white)
            ctx.blob(Sh.oval(-5.5, -46, 4.2, 5.2), b, 1.4)
            ctx.blob(Sh.oval(5.5, -46, 4.2, 5.2), b, 1.4)
            ctx.paint(Sh.circle(-5.5, -46, 1.4), .seekInk)
            ctx.paint(Sh.circle(5.5, -46, 1.4), .seekInk)
            ctx.blob(Sh.oval(0, -39, 3.2, 2.2), b, 1.3)
            ctx.ink(Sh.smile(0, -36, 2.4), 1.3)
        }
    }

    static func crocodile() -> Figure {
        Figure(100, 32) { ctx, t in
            let g = Pal.c("#4f8a3c")
            let open = CGFloat(sin(t * 1.6)) * 3
            ctx.blob(Sh.oval(-8, -10, 36, 8.5), g)
            for i in 0..<4 {
                let x = -30 + CGFloat(i) * 14
                ctx.blob(Sh.poly([pt(x, -17), pt(x + 4, -24), pt(x + 8, -17)]), g, 1.4)
            }
            ctx.blob(Sh.poly([pt(20, -14), pt(46, -16), pt(44, -8), pt(20, -8)]), g, 1.8)
            ctx.blob(Sh.poly([pt(22, -8), pt(44, -8 + open), pt(40, -3 + open), pt(22, -5)]), Pal.c("#d5e2b0"), 1.6)
            ctx.paint(Sh.circle(30, -11, 1.1), .white)
            ctx.paint(Sh.circle(36, -10, 1.1), .white)
            ctx.blob(Sh.circle(36, -18, 3.6), .white, 1.4)
            ctx.paint(Sh.circle(37, -18, 1.6), .seekInk)
        }
    }

    static func nest() -> Figure {
        Figure(44, 24) { ctx, _ in
            ctx.blob(Sh.oval(0, -7, 20, 8), Pal.c("#c49255"))
            ctx.ink(Sh.curve(-16, -8, -6, -16, 2, -8), 1.7, Pal.woodDark)
            ctx.ink(Sh.curve(-4, -6, 8, -18, 16, -7), 1.7, Pal.woodDark)
            ctx.blob(Sh.oval(-7, -13, 5.2, 7), Pal.cream, 1.6)
            ctx.blob(Sh.oval(6, -14, 5.2, 7), .white, 1.6)
            ctx.blob(Sh.oval(0, -17, 4.6, 6.4), Pal.c("#fff6e4"), 1.6)
        }
    }

    /// 야자수. 잎이 살랑여요.
    static func palm(_ h: CGFloat) -> Figure {
        let w = h * 0.95
        return Figure(w, h) { ctx, t in
            let s = CGFloat(sin(t * 1.3)) * 4
            ctx.limb(Sh.curve(0, 0, 8, -h * 0.4, 2, -h * 0.7), Pal.trunk, 8)
            let top = -h * 0.7
            for i in 0..<6 {
                let a = -Double.pi + Double(i) / 5 * Double.pi
                let x = CGFloat(cos(a)) * h * 0.46 + s
                let y = top + CGFloat(sin(a)) * h * 0.18 - 6
                ctx.limb(Sh.curve(2, top, x * 0.35, top - 18, x, y), Pal.leafDark, 4.2)
            }
            ctx.blob(Sh.circle(10, top + 12, 4.2), Pal.c("#6f4a2d"), 1.4)
            ctx.blob(Sh.circle(-4, top + 14, 3.8), Pal.c("#6f4a2d"), 1.4)
        }
    }

    // MARK: - 바닷가 · 농장 · 놀이공원 · 우주

    static func fish(_ col: Color) -> Figure {
        Figure(56, 28) { ctx, t in
            let flap = CGFloat(sin(t * 4)) * 3
            ctx.blob(Sh.oval(2, -12, 20, 10), col)
            ctx.blob(Sh.poly([pt(-18, -12), pt(-28, -12 - flap), pt(-28, -12 + flap)]), col, 1.6)
            ctx.blob(Sh.poly([pt(10, -20), pt(16, -28), pt(18, -18)]), col, 1.4)
            ctx.paint(Sh.circle(14, -14, 2.2), .white)
            ctx.paint(Sh.circle(14.6, -14, 1.1), .seekInk)
            ctx.ink(Sh.seg(20, -10, 26, -8), 1.4, Pal.orange)
        }
    }

    static func crab(_ col: Color = Pal.red) -> Figure {
        Figure(54, 32) { ctx, t in
            let claw = CGFloat(sin(t * 3)) * 2
            ctx.limb(Sh.curve(-10, -8, -22, -18 + claw, -28, -10), col, 3.2)
            ctx.limb(Sh.curve(10, -8, 22, -18 - claw, 28, -10), col, 3.2)
            ctx.blob(Sh.circle(-28, -10, 5), col, 1.5)
            ctx.blob(Sh.circle(28, -10, 5), col, 1.5)
            for i in 0..<3 {
                let x = -8 + CGFloat(i) * 8
                ctx.limb(Sh.seg(x, -4, x - 4, 2), col, 2.4)
                ctx.limb(Sh.seg(x, -4, x + 4, 2), col, 2.4)
            }
            ctx.blob(Sh.oval(0, -12, 16, 10), col)
            ctx.paint(Sh.circle(-5, -14, 1.6), .seekInk)
            ctx.paint(Sh.circle(5, -14, 1.6), .seekInk)
        }
    }

    static func starfish(_ col: Color = Pal.orange) -> Figure {
        Figure(40, 40) { ctx, _ in
            ctx.blob(Sh.star(0, -18, 18, 8), col)
            ctx.paint(Sh.circle(-4, -20, 1.4), .seekInk)
            ctx.paint(Sh.circle(4, -20, 1.4), .seekInk)
            ctx.ink(Sh.smile(0, -16, 3), 1.2)
        }
    }

    static func seagull() -> Figure {
        Figure(48, 28) { ctx, t in
            let flap = CGFloat(sin(t * 5)) * 5
            ctx.limb(Sh.curve(-4, -14, -18, -22 - flap, -30, -12), .white, 3.2)
            ctx.limb(Sh.curve(4, -14, 18, -22 + flap, 30, -12), .white, 3.2)
            ctx.blob(Sh.oval(0, -12, 10, 7), .white)
            ctx.blob(Sh.circle(8, -16, 5), .white, 1.5)
            ctx.paint(Sh.circle(9.5, -17, 1.1), .seekInk)
            ctx.blob(Sh.poly([pt(12, -15), pt(20, -13), pt(12, -12)]), Pal.orange, 1.2)
        }
    }

    static func lighthouse() -> Figure {
        Figure(70, 160) { ctx, t in
            let glow = 0.55 + 0.35 * CGFloat((sin(t * 2) + 1) / 2)
            ctx.blob(Sh.poly([pt(-28, 0), pt(-18, -110), pt(18, -110), pt(28, 0)]), Pal.c("#f4efe4"))
            ctx.paint(Sh.rect(-18, -70, 36, 12), Pal.red)
            ctx.paint(Sh.rect(-18, -40, 36, 12), Pal.red)
            ctx.blob(Sh.rect(-24, -122, 48, 16, 3), Pal.c("#d8dde6"))
            ctx.blob(Sh.poly([pt(-28, -122), pt(0, -148), pt(28, -122)]), Pal.red)
            ctx.paint(Sh.circle(0, -114, 8), Pal.yellow.opacity(glow))
            ctx.ink(Sh.circle(0, -114, 8), 1.6, Pal.orange.opacity(0.7))
        }
    }

    static func sandcastle() -> Figure {
        Figure(90, 70) { ctx, _ in
            let s = Pal.c("#e8d39a")
            ctx.blob(Sh.rect(-30, -36, 60, 36, 4), s)
            ctx.blob(Sh.rect(-42, -28, 18, 28, 3), s)
            ctx.blob(Sh.rect(24, -28, 18, 28, 3), s)
            ctx.blob(Sh.rect(-12, -58, 24, 26, 3), s)
            for x in [-36, -6, 12, 30] as [CGFloat] {
                ctx.blob(Sh.poly([pt(x, -28), pt(x + 6, -38), pt(x + 12, -28)]), s, 1.4)
            }
            ctx.blob(Sh.rect(-6, -24, 12, 16, 2), Pal.c("#c9b07a"), 1.4)
            ctx.blob(Sh.circle(0, -64, 4), Pal.red, 1.3)
        }
    }

    static func surfboard(_ col: Color) -> Figure {
        Figure(28, 70) { ctx, _ in
            ctx.blob(Sh.oval(0, -34, 10, 32), col)
            ctx.paint(Sh.rect(-2, -50, 4, 30), .white.opacity(0.7))
        }
    }

    static func cow() -> Figure {
        Figure(72, 52) { ctx, _ in
            ctx.blob(Sh.oval(-18, -6, 8, 5), Pal.c("#f5f5f5"))
            ctx.blob(Sh.oval(14, -6, 8, 5), Pal.c("#f5f5f5"))
            ctx.blob(Sh.oval(0, -22, 24, 16), .white)
            ctx.blob(Sh.oval(-8, -28, 8, 6), Pal.c("#3a3330"), 1.5)
            ctx.blob(Sh.oval(10, -18, 7, 5), Pal.c("#3a3330"), 1.5)
            ctx.blob(Sh.circle(-18, -40, 5), .white, 1.5)
            ctx.blob(Sh.circle(10, -40, 5), .white, 1.5)
            ctx.blob(Sh.oval(-4, -36, 16, 12), .white)
            ctx.blob(Sh.oval(-4, -32, 8, 5), Pal.pink, 1.4)
            ctx.paint(Sh.circle(-10, -38, 1.4), .seekInk)
            ctx.paint(Sh.circle(2, -38, 1.4), .seekInk)
            ctx.limb(Sh.curve(20, -24, 34, -20, 30, -8), Pal.c("#f5f5f5"), 3)
        }
    }

    static func chicken() -> Figure {
        Figure(40, 42) { ctx, t in
            let bob = CGFloat(sin(t * 3)) * 1.5
            ctx.blob(Sh.oval(0, -14 + bob, 12, 10), .white)
            ctx.blob(Sh.circle(8, -28 + bob, 8), .white)
            ctx.blob(Sh.poly([pt(6, -34 + bob), pt(10, -42 + bob), pt(14, -34 + bob)]), Pal.red, 1.3)
            ctx.blob(Sh.poly([pt(14, -28 + bob), pt(22, -26 + bob), pt(14, -24 + bob)]), Pal.orange, 1.2)
            ctx.paint(Sh.circle(10, -29 + bob, 1.3), .seekInk)
            ctx.limb(Sh.seg(-4, -6, -4, 0), Pal.orange, 2)
            ctx.limb(Sh.seg(4, -6, 4, 0), Pal.orange, 2)
        }
    }

    static func pig() -> Figure {
        Figure(54, 40) { ctx, _ in
            let pink = Pal.c("#f4a7b9")
            ctx.blob(Sh.oval(-14, -4, 6, 4), pink)
            ctx.blob(Sh.oval(12, -4, 6, 4), pink)
            ctx.blob(Sh.oval(0, -18, 20, 14), pink)
            ctx.blob(Sh.circle(-16, -26, 5), pink, 1.5)
            ctx.blob(Sh.circle(10, -28, 9), pink)
            ctx.blob(Sh.oval(12, -24, 6, 4), Pal.pink, 1.3)
            ctx.paint(Sh.circle(9, -30, 1.3), .seekInk)
            ctx.paint(Sh.circle(14, -30, 1.3), .seekInk)
            ctx.limb(Sh.curve(18, -18, 28, -10, 24, -4), pink, 2.8)
        }
    }

    static func tractor(_ col: Color) -> Figure {
        Figure(90, 54) { ctx, _ in
            ctx.blob(Sh.circle(-22, -12, 14), Pal.c("#3a3330"))
            ctx.blob(Sh.circle(-22, -12, 7), Pal.stone)
            ctx.blob(Sh.circle(22, -8, 10), Pal.c("#3a3330"))
            ctx.blob(Sh.circle(22, -8, 5), Pal.stone)
            ctx.blob(Sh.rect(-8, -28, 40, 18, 4), col)
            ctx.blob(Sh.rect(8, -46, 22, 20, 3), col)
            ctx.blob(Sh.rect(12, -42, 12, 10, 2), Pal.c("#bfe0f5"), 1.4)
            ctx.blob(Sh.rect(-28, -24, 18, 10, 2), Pal.yellow, 1.5)
        }
    }

    static func barn() -> Figure {
        Figure(160, 120) { ctx, _ in
            ctx.blob(Sh.rect(-70, -70, 140, 70, 4), Pal.red)
            ctx.blob(Sh.poly([pt(-78, -70), pt(0, -118), pt(78, -70)]), Pal.c("#f4efe4"))
            ctx.blob(Sh.rect(-18, -40, 36, 40, 2), Pal.wood)
            ctx.ink(Sh.seg(0, -40, 0, 0), 2, Pal.woodDark)
            ctx.blob(Sh.rect(-50, -55, 18, 16, 2), Pal.c("#bfe0f5"), 1.4)
            ctx.blob(Sh.rect(32, -55, 18, 16, 2), Pal.c("#bfe0f5"), 1.4)
        }
    }

    static func windmill() -> Figure {
        Figure(80, 140) { ctx, t in
            ctx.blob(Sh.poly([pt(-16, 0), pt(-8, -100), pt(8, -100), pt(16, 0)]), Pal.c("#efe2a8"))
            ctx.blob(Sh.circle(0, -100, 8), Pal.wood)
            var arm = ctx.moved(0, -100)
            arm.rotate(by: .radians(t * 0.8))
            for i in 0..<4 {
                var a = arm
                a.rotate(by: .degrees(Double(i) * 90))
                a.blob(Sh.rect(-4, -52, 8, 52, 2), .white, 1.5)
            }
        }
    }

    static func ferrisCabin(_ col: Color) -> Figure {
        Figure(36, 40) { ctx, _ in
            ctx.blob(Sh.rect(-14, -32, 28, 24, 4), col)
            ctx.blob(Sh.rect(-10, -28, 20, 12, 2), Pal.c("#bfe0f5"), 1.3)
            ctx.limb(Sh.seg(0, -32, 0, -40), Pal.stone, 2.4)
        }
    }

    static func balloonCart(_ col: Color) -> Figure {
        Figure(70, 70) { ctx, t in
            let bob = CGFloat(sin(t * 2)) * 3
            ctx.blob(Sh.rect(-22, -22, 44, 22, 4), Pal.wood)
            ctx.blob(Sh.circle(-16, -4, 7), Pal.c("#3a3330"))
            ctx.blob(Sh.circle(16, -4, 7), Pal.c("#3a3330"))
            for (i, c) in [col, Pal.yellow, Pal.blue, Pal.pink].enumerated() {
                let x = -18 + CGFloat(i) * 12
                ctx.blob(Sh.circle(x, -48 + bob, 9), c)
                ctx.ink(Sh.seg(x, -40 + bob, 0, -22), 1.2, .seekInk)
            }
        }
    }

    static func cottonCandy() -> Figure {
        Figure(36, 52) { ctx, _ in
            ctx.limb(Sh.seg(0, 0, 0, -28), Pal.wood, 3)
            ctx.merged([Sh.circle(-6, -38, 12), Sh.circle(6, -40, 11), Sh.circle(0, -48, 10)], Pal.pink, 1.8)
        }
    }

    static func rocket() -> Figure {
        Figure(56, 100) { ctx, t in
            let flame = 8 + CGFloat(sin(t * 8)) * 4
            ctx.blob(Sh.poly([pt(-16, -20), pt(-16, -70), pt(0, -96), pt(16, -70), pt(16, -20)]), Pal.c("#f4efe4"))
            ctx.blob(Sh.poly([pt(-16, -50), pt(-28, -28), pt(-16, -28)]), Pal.red, 1.5)
            ctx.blob(Sh.poly([pt(16, -50), pt(28, -28), pt(16, -28)]), Pal.red, 1.5)
            ctx.blob(Sh.circle(0, -62, 8), Pal.c("#9fd3ea"), 1.5)
            ctx.paint(Sh.rect(-16, -20, 32, 12), Pal.red)
            ctx.blob(Sh.poly([pt(-10, -8), pt(0, flame), pt(10, -8)]), Pal.orange, 1.4)
            ctx.blob(Sh.poly([pt(-5, -8), pt(0, flame * 0.6), pt(5, -8)]), Pal.yellow, 1.2)
        }
    }

    static func planet(_ col: Color, ring: Bool = false) -> Figure {
        Figure(ring ? 70 : 48, ring ? 50 : 48) { ctx, _ in
            if ring {
                ctx.ink(Sh.oval(0, -24, 32, 8), 3, Pal.c("#d7c39a"))
            }
            ctx.blob(Sh.circle(0, -24, 20), col)
            ctx.paint(Sh.circle(-6, -28, 5), col.opacity(0.55))
            ctx.paint(Sh.circle(8, -18, 4), .white.opacity(0.35))
        }
    }

    static func alien() -> Figure {
        Figure(40, 52) { ctx, t in
            let blink = sin(t * 2) > 0.85
            let g = Pal.c("#8bc34a")
            ctx.limb(Sh.seg(-8, -8, -14, 0), g, 2.6)
            ctx.limb(Sh.seg(8, -8, 14, 0), g, 2.6)
            ctx.blob(Sh.oval(0, -18, 12, 14), g)
            ctx.blob(Sh.circle(0, -40, 12), g)
            ctx.limb(Sh.seg(-8, -48, -14, -58), g, 2)
            ctx.limb(Sh.seg(8, -48, 14, -58), g, 2)
            if blink {
                ctx.ink(Sh.seg(-5, -42, -1, -42), 1.6)
                ctx.ink(Sh.seg(1, -42, 5, -42), 1.6)
            } else {
                ctx.blob(Sh.oval(-4, -42, 4, 5), .white, 1.2)
                ctx.blob(Sh.oval(4, -42, 4, 5), .white, 1.2)
                ctx.paint(Sh.circle(-4, -42, 1.5), .seekInk)
                ctx.paint(Sh.circle(4, -42, 1.5), .seekInk)
            }
        }
    }

    static func satellite() -> Figure {
        Figure(64, 36) { ctx, t in
            let spin = CGFloat(sin(t)) * 2
            ctx.blob(Sh.rect(-10, -22, 20, 16, 3), Pal.stone)
            ctx.blob(Sh.rect(-28 + spin, -20, 14, 12, 2), Pal.blue)
            ctx.blob(Sh.rect(14 - spin, -20, 14, 12, 2), Pal.blue)
            ctx.blob(Sh.circle(0, -14, 4), Pal.yellow, 1.3)
        }
    }

    static func astronaut() -> Figure {
        Figure(40, 58) { ctx, _ in
            ctx.blob(Sh.oval(0, -18, 12, 16), .white)
            ctx.blob(Sh.circle(0, -42, 12), .white)
            ctx.blob(Sh.oval(0, -42, 8, 7), Pal.c("#9fd3ea"), 1.5)
            ctx.blob(Sh.rect(-14, -22, 8, 12, 2), .white, 1.4)
            ctx.blob(Sh.rect(6, -22, 8, 12, 2), .white, 1.4)
            ctx.paint(Sh.circle(0, -20, 3), Pal.orange)
        }
    }

    static func chest(open: Bool) -> (back: Art, front: Art) {
        let wood = Pal.c("#a0704a")
        let back: Art = { ctx, _ in
            ctx.blob(Sh.rect(-28, -28, 56, 28, 4), wood)
            if open {
                ctx.paint(Sh.oval(0, -20, 14, 8), Pal.yellow.opacity(0.85))
            }
        }
        let front: Art = { ctx, _ in
            if open {
                var lid = ctx
                lid.translateBy(x: 0, y: -28)
                lid.rotate(by: .degrees(-70))
                lid.blob(Sh.rect(-28, -14, 56, 14, 3), Pal.c("#c08a5a"))
                lid.paint(Sh.rect(-4, -10, 8, 8), Pal.yellow)
            } else {
                ctx.blob(Sh.rect(-28, -42, 56, 16, 3), Pal.c("#c08a5a"))
                ctx.paint(Sh.rect(-4, -38, 8, 10), Pal.yellow)
                ctx.ink(Sh.seg(-28, -28, 28, -28), 2)
            }
            ctx.blob(Sh.rect(-28, -28, 56, 28, 4), wood)
            ctx.paint(Sh.rect(-4, -22, 8, 10), Pal.yellow)
        }
        return (back, front)
    }

    static func giantShell(_ w: CGFloat, open: Bool) -> Figure {
        let h = w * 0.72
        return Figure(w, h) { ctx, _ in
            let c = Pal.c("#f4c4d4")
            if open {
                ctx.blob(Sh.dome(0, -4, w * 0.42, h * 0.55), Pal.c("#fff0f5"), 2)
                ctx.blob(Sh.dome(0, -h * 0.35, w * 0.38, h * 0.4), c, 2)
            } else {
                ctx.blob(Sh.dome(0, 0, w * 0.45, h * 0.85), c)
                ctx.ink(Sh.curve(-w * 0.3, -h * 0.25, 0, -h * 0.7, w * 0.3, -h * 0.25), 1.6, Pal.pink)
            }
        }
    }

    static func hayBale(open: Bool) -> Figure {
        Figure(80, 48) { ctx, _ in
            let hay = Pal.c("#e6c86a")
            if open {
                ctx.blob(Sh.oval(0, -14, 34, 14), hay)
                ctx.ink(Sh.seg(-20, -18, 20, -10), 1.5, Pal.c("#c4a36a"))
                ctx.ink(Sh.seg(-16, -8, 22, -16), 1.5, Pal.c("#c4a36a"))
            } else {
                ctx.blob(Sh.oval(0, -18, 36, 18), hay)
                ctx.ink(Sh.oval(0, -18, 24, 10), 1.6, Pal.c("#c4a36a"))
                ctx.ink(Sh.seg(-30, -18, 30, -18), 2, Pal.c("#b08968"))
            }
        }
    }

    static func stageCurtain(_ col: Color, open: Bool) -> Art {
        { ctx, _ in
            ctx.blob(Sh.rect(-50, -90, 100, 16, 3), Pal.wood)
            if open {
                ctx.blob(Sh.rect(-50, -74, 22, 74, 4), col)
                ctx.blob(Sh.rect(28, -74, 22, 74, 4), col)
                for i in 0..<3 {
                    let y = -70 + CGFloat(i) * 18
                    ctx.ink(Sh.seg(-48, y, -30, y + 8), 1.4, col.opacity(0.7))
                    ctx.ink(Sh.seg(30, y, 48, y + 8), 1.4, col.opacity(0.7))
                }
            } else {
                ctx.blob(Sh.rect(-50, -74, 100, 74, 4), col)
                for i in 0..<5 {
                    let x = -40 + CGFloat(i) * 20
                    ctx.ink(Sh.curve(x, -74, x + 6, -40, x, 0), 2, Pal.c("#2f2a26").opacity(0.25))
                }
            }
        }
    }
}
