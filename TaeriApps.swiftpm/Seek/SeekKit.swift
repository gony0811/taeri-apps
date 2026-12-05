import SwiftUI

// 숨은그림 찾기에서 쓰는 그리기 도구 모음.
// 모든 그림은 "발밑"이 (0, 0)이고 위쪽이 -y 방향이에요.

/// 그리기 함수: (그릴 곳, 시간) → 그림
typealias Art = (GraphicsContext, Double) -> Void

/// 그림 하나와 그 크기(발밑 기준 너비·높이). 크기는 화면 밖 판정과 누르기 판정에 써요.
struct Figure {
    let art: Art
    let size: CGSize

    init(_ w: CGFloat, _ h: CGFloat, _ art: @escaping Art) {
        self.size = CGSize(width: w, height: h)
        self.art = art
    }
}

@inline(__always) func pt(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }

extension Color {
    static let seekInk = Color(hex: "#2f2a26")
    static let seekPaper = Color(hex: "#fbf5e8")
}

/// 자주 쓰는 색
enum Pal {
    static func c(_ h: String) -> Color { Color(hex: h) }

    static let skins = ["#f8d7bd", "#eebf9a", "#d39a6e", "#9a6644"].map { Color(hex: $0) }
    // 노랑·빨강은 일부러 뺐어요 (태리·목표물과 헷갈리지 않게)
    static let shirts = ["#5b8def", "#4cb07a", "#9b6fd6", "#f39a3d", "#3fb6c6", "#8a96a3",
                         "#e86f8a", "#6a7bd1", "#8bc34a", "#d98c5f", "#5aa6a0"].map { Color(hex: $0) }
    static let pants = ["#3d5a80", "#5a4a42", "#2f3e46", "#6b705c", "#4a4e69", "#7a6a5a"].map { Color(hex: $0) }
    static let hairs = ["#2b211c", "#5a3a22", "#8a5a32", "#d9a441", "#1f1f1f", "#a33b20"].map { Color(hex: $0) }
    static let calm = ["#5b8def", "#4cb07a", "#9b6fd6", "#3fb6c6"].map { Color(hex: $0) }

    static let grass = c("#c4e3a4")
    static let grassDark = c("#9fca7e")
    static let leaf = c("#7cc46a")
    static let leafDark = c("#5ea956")
    static let leafLight = c("#9bd47c")
    static let pineGreen = c("#4f9a63")
    static let trunk = c("#9a6b46")
    static let sky = c("#cfe8f7")
    static let water = c("#9fd3ea")
    static let waterDark = c("#7fc0dc")
    static let dirt = c("#ead6ad")
    static let stone = c("#bdb8b1")
    static let snow = c("#ffffff")
    static let snowShade = c("#e2edf6")
    static let ice = c("#d3eaf7")
    static let wood = c("#c08a5a")
    static let woodDark = c("#8d5f3c")
    static let cone = c("#e8b46a")

    static let red = c("#e8453c")
    static let yellow = c("#f6c945")
    static let pink = c("#f49ac1")
    static let orange = c("#f28c28")
    static let blue = c("#3f8fd2")
    static let brown = c("#a0704a")
    static let dark = c("#3a3330")
    static let grey = c("#a9a9a9")
    static let cream = c("#fff4dc")
    static let interior = c("#4b3b33")
}

/// 도형 만들기
enum Sh {
    static func circle(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    static func oval(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }

    static func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ r: CGFloat = 0) -> Path {
        let rc = CGRect(x: x, y: y, width: w, height: h)
        return r > 0 ? Path(roundedRect: rc, cornerRadius: r, style: .continuous) : Path(rc)
    }

    static func poly(_ pts: [CGPoint], close: Bool = true) -> Path {
        var p = Path()
        guard let first = pts.first else { return p }
        p.move(to: first)
        for q in pts.dropFirst() { p.addLine(to: q) }
        if close { p.closeSubpath() }
        return p
    }

    static func seg(_ x1: CGFloat, _ y1: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(x1, y1))
        p.addLine(to: pt(x2, y2))
        return p
    }

    /// 2차 곡선 하나
    static func curve(_ x1: CGFloat, _ y1: CGFloat, _ cx: CGFloat, _ cy: CGFloat, _ x2: CGFloat, _ y2: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(x1, y1))
        p.addQuadCurve(to: pt(x2, y2), control: pt(cx, cy))
        return p
    }

    /// 바닥이 평평한 둥근 지붕 모양 (바닥 중심 cx, by / 반너비 r / 높이 h)
    static func dome(_ cx: CGFloat, _ by: CGFloat, _ r: CGFloat, _ h: CGFloat) -> Path {
        var p = Path()
        p.move(to: pt(cx - r, by))
        let k: CGFloat = h * 1.33
        p.addCurve(to: pt(cx + r, by), control1: pt(cx - r, by - k), control2: pt(cx + r, by - k))
        p.closeSubpath()
        return p
    }

    static func smile(_ cx: CGFloat, _ cy: CGFloat, _ w: CGFloat) -> Path {
        curve(cx - w, cy, cx, cy + w * 0.9, cx + w, cy)
    }

    static func star(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat, _ r2: CGFloat) -> Path {
        var pts: [CGPoint] = []
        for i in 0..<10 {
            let a = -Double.pi / 2 + Double(i) * Double.pi / 5
            let rr = i % 2 == 0 ? r : r2
            pts.append(pt(cx + rr * CGFloat(cos(a)), cy + rr * CGFloat(sin(a))))
        }
        return poly(pts)
    }
}

extension GraphicsContext {
    /// 색을 채우고 테두리를 그린다
    func blob(_ p: Path, _ c: Color, _ lw: CGFloat = 2.4) {
        fill(p, with: .color(c))
        stroke(p, with: .color(.seekInk), style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
    }

    /// 선만 그린다
    func ink(_ p: Path, _ lw: CGFloat = 2.4, _ c: Color = .seekInk) {
        stroke(p, with: .color(c), style: StrokeStyle(lineWidth: lw, lineCap: .round, lineJoin: .round))
    }

    /// 채우기만
    func paint(_ p: Path, _ c: Color) {
        fill(p, with: .color(c))
    }

    /// 여러 도형을 한 덩어리로: 바깥 테두리만 보이게
    func merged(_ ps: [Path], _ c: Color, _ lw: CGFloat = 2.4) {
        let st = StrokeStyle(lineWidth: lw * 2, lineCap: .round, lineJoin: .round)
        for p in ps { stroke(p, with: .color(.seekInk), style: st) }
        for p in ps { fill(p, with: .color(c)) }
    }

    /// 테두리 있는 굵은 선 (팔·다리·꼬리)
    func limb(_ p: Path, _ c: Color, _ w: CGFloat) {
        stroke(p, with: .color(.seekInk), style: StrokeStyle(lineWidth: w + 4.4, lineCap: .round, lineJoin: .round))
        stroke(p, with: .color(c), style: StrokeStyle(lineWidth: w, lineCap: .round, lineJoin: .round))
    }

    /// 옮기고(·키우고·뒤집은) 새 그리기 판
    func moved(_ x: CGFloat, _ y: CGFloat, scale: CGFloat = 1, flip: Bool = false) -> GraphicsContext {
        var c = self
        c.translateBy(x: x, y: y)
        if scale != 1 || flip {
            c.scaleBy(x: flip ? -scale : scale, y: scale)
        }
        return c
    }

    func rotated(_ radians: Double) -> GraphicsContext {
        var c = self
        c.rotate(by: .radians(radians))
        return c
    }
}

/// 항상 같은 순서로 나오는 난수 (그림 배치가 매번 똑같게)
struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    init(seed: UInt64) { state = seed &* 0x9E37_79B9_7F4A_7C15 &+ 1 }

    mutating func next() -> UInt64 {
        state &+= 0x9E37_79B9_7F4A_7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
        z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
        return z ^ (z >> 31)
    }

    mutating func r(_ a: CGFloat, _ b: CGFloat) -> CGFloat {
        a + (b - a) * CGFloat(Double(next() >> 11) / Double(1 << 53))
    }

    mutating func chance(_ p: Double) -> Bool {
        Double(next() >> 11) / Double(1 << 53) < p
    }

    mutating func pick<T>(_ a: [T]) -> T {
        a[Int(next() % UInt64(a.count))]
    }

    mutating func unit() -> Double {
        Double(next() >> 11) / Double(1 << 53)
    }
}

/// 앱이 켜진 뒤 흐른 시간 (애니메이션용)
enum SeekClock {
    static let start = Date()
    static func t(_ d: Date = Date()) -> Double { d.timeIntervalSince(start) }
}

func seekFont(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}
