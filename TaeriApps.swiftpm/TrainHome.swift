import SwiftUI

// MARK: - 기차 홈 (시안 D: 플레이매트 지도형)

struct TrainHomeView: View {
    let open: (PlayKind) -> Void
    var forceWide: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launching: PlayKind?

    private let plays = PlayKind.allCases

    var body: some View {
        GeometryReader { geo in
            let wide = forceWide || geo.size.width >= geo.size.height
            let pad: CGFloat = wide ? 28 : 22
            let headerH: CGFloat = wide ? 112 : 124

            ZStack {
                Color(hex: "#f6ead6").ignoresSafeArea()

                // 베이지 테두리 쪽 구름·별 (목업처럼 깔개 밖도 채움)
                OuterBeigeDecor(size: geo.size, reduceMotion: reduceMotion)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                VStack(spacing: 0) {
                    header(wide: wide)
                        .frame(height: headerH)
                        .padding(.top, wide ? 6 : 12)

                    playmat(size: CGSize(
                        width: geo.size.width - pad * 2,
                        height: max(260, geo.size.height - headerH - pad * 2 - (wide ? 6 : 28))
                    ), wide: wide)
                    .padding(.horizontal, pad)
                    .padding(.bottom, pad)
                }
            }
            .accessibilityElement(children: .contain)
        }
    }

    private func header(wide: Bool) -> some View {
        VStack(spacing: 6) {
            (Text("태리").foregroundColor(.crayon) + Text("의 놀이터").foregroundColor(.ink))
                .font(.system(size: wide ? 62 : 54, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text("무엇을 하고 놀까?")
                .font(.system(size: wide ? 24 : 22, weight: .bold, design: .rounded))
                .foregroundColor(.soft)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    // MARK: 깔개

    private func playmat(size: CGSize, wide: Bool) -> some View {
        let radius: CGFloat = wide ? 48 : 40
        let spacing: CGFloat = wide ? 10 : 8
        // 기차 전체가 깔개 폭의 약 3/4 (기관차 1.1칸 + 놀이 칸 + 빈 칸 0.9칸)
        let units = 1.1 + CGFloat(plays.count) + 0.9
        let avail = size.width * 0.76 - spacing * CGFloat(plays.count + 1) - 12
        let carW = max(96, min(avail / units, size.height * 0.34 / 0.9))
        let carH = carW * 0.9
        let k = carW / 170 // 선로 굵기 비율
        let track = TrackGeo(size)

        return ZStack(alignment: .topLeading) {
            // 초록 깔개
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(Color(hex: "#a7cf6c"))
                .overlay(
                    RoundedRectangle(cornerRadius: radius, style: .continuous)
                        .stroke(Color(hex: "#8dbb55"), lineWidth: 5)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 10, y: 6)

            Group {
                // 장식 (구름이 살짝 둥실)
                TimelineView(.animation(minimumInterval: reduceMotion ? 3600 : 1.0 / 15, paused: reduceMotion)) { tl in
                    let t = reduceMotion ? 0.0 : tl.date.timeIntervalSinceReferenceDate
                    Canvas { ctx, canvasSize in
                        drawMatDecor(ctx, canvasSize, t: t)
                    }
                }

                // 선로 (움직이지 않아서 따로 그려요)
                Canvas { ctx, _ in
                    drawTrack(ctx, track, k: k)
                }
            }
            .frame(width: size.width, height: size.height)
            .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            .allowsHitTesting(false)

            // 선로 옆 표지판
            ForEach(Array(signSpots(track, k: k).enumerated()), id: \.offset) { _, spot in
                TrackSign(color: spot.color, symbol: spot.symbol, side: 50 * max(k, 0.8))
                    .position(spot.point)
            }
            .accessibilityHidden(true)

            // 기차: 바퀴 아래가 선로 가운데에 오도록
            trainRow(carW: carW, carH: carH, spacing: spacing)
                .frame(width: size.width, height: track.railY + 3 * k + 6, alignment: .bottom)
        }
        .frame(width: size.width, height: size.height)
    }

    private func trainRow(carW: CGFloat, carH: CGFloat, spacing: CGFloat) -> some View {
        HStack(alignment: .bottom, spacing: spacing) {
            EngineCarView(
                width: carW * 1.1,
                reduceMotion: reduceMotion,
                paused: launching != nil
            )

            ForEach(plays) { kind in
                PlayCarView(
                    kind: kind,
                    width: carW,
                    height: carH,
                    reduceMotion: reduceMotion,
                    isLaunching: launching == kind,
                    dimmed: launching != nil && launching != kind
                ) {
                    launch(kind)
                }
            }

            // 앞으로 놀이가 늘면 칸이 생기고, 지금은 + 힌트
            FutureCarView(width: carW * 0.9, height: carH)
                .accessibilityHidden(true)
                .allowsHitTesting(false)
        }
        .padding(.horizontal, 6)
    }

    private func launch(_ kind: PlayKind) {
        guard launching == nil else { return }
        launching = kind
        let settle = reduceMotion ? 0.05 : 0.35
        DispatchQueue.main.asyncAfter(deadline: .now() + settle) {
            open(kind)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                launching = nil
            }
        }
    }

    // MARK: 깔개 장식

    private func drawMatDecor(_ ctx: GraphicsContext, _ size: CGSize, t: Double) {
        let w = size.width
        let h = size.height
        var r = SeededRNG(seed: 21)

        // 풀 얼룩 (밝고 어두운 무늬)
        for i in 0..<22 {
            let x = r.r(20, w - 20)
            let y = r.r(20, h - 20)
            let rx = r.r(30, 80)
            let ry = r.r(16, 34)
            let col = i % 2 == 0 ? Color(hex: "#b6d97e") : Color(hex: "#97c25c")
            ctx.paint(Sh.oval(x, y, rx, ry), col.opacity(0.45))
        }

        // 작은 점·잎
        for i in 0..<34 {
            let x = r.r(14, w - 14)
            let y = r.r(14, h - 14)
            if i % 3 == 0 {
                ctx.paint(Sh.oval(x, y, 5, 3.4), Color(hex: "#6e9e3c").opacity(0.55))
            } else {
                ctx.paint(Sh.circle(x, y, r.r(2.5, 5)), Color(hex: "#d4ec9e").opacity(0.7))
            }
        }

        // 풀 덤불
        for _ in 0..<16 {
            let x = r.r(24, w - 24)
            let y = r.r(30, h - 20)
            let c = ctx.moved(x, y)
            let col = Color(hex: "#7fae46").opacity(0.75)
            c.ink(Sh.curve(0, 0, -2, -8, -7, -13), 2.2, col)
            c.ink(Sh.curve(0, 0, 0, -9, 1, -16), 2.2, col)
            c.ink(Sh.curve(0, 0, 3, -8, 8, -12), 2.2, col)
        }

        // 구름 (깔개 안)
        drawCloud(ctx, at: pt(w * 0.20, h * 0.17), scale: 1.25, t: t)
        drawCloud(ctx, at: pt(w * 0.46, h * 0.16), scale: 1.0, t: t + 1)
        drawCloud(ctx, at: pt(w * 0.70, h * 0.88), scale: 1.2, t: t + 2)
        drawCloud(ctx, at: pt(w * 0.23, h * 0.31), scale: 0.6, t: t + 0.5)
        drawCloud(ctx, at: pt(w * 0.82, h * 0.30), scale: 0.6, t: t + 1.4)
        drawCloud(ctx, at: pt(w * 0.24, h * 0.85), scale: 0.7, t: t + 2.3)

        // 큰 별 (목업 자리)
        let stars: [(CGFloat, CGFloat, CGFloat, String)] = [
            (0.10, 0.18, 22, "#f59cc0"),
            (0.66, 0.13, 22, "#4a9be0"),
            (0.05, 0.36, 15, "#f6c945"),
            (0.17, 0.86, 22, "#3fae6a"),
            (0.37, 0.83, 24, "#f8b04a"),
            (0.86, 0.86, 22, "#f7a9b8"),
            (0.94, 0.78, 18, "#f6c945"),
            (0.54, 0.30, 10, "#f6c945"),
        ]
        for (x, y, s, hex) in stars {
            let p = Sh.star(w * x, h * y, s, s * 0.5)
            ctx.fill(p, with: .color(Color(hex: hex)))
            ctx.stroke(p, with: .color(Color.white.opacity(0.35)), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
        }
    }

    private func drawCloud(_ ctx: GraphicsContext, at p: CGPoint, scale: CGFloat, t: Double) {
        let bob = reduceMotion ? 0 : CGFloat(sin(t * 0.7)) * 3
        let c = ctx.moved(p.x, p.y + bob, scale: scale)
        let col = Color(hex: "#eef6dc").opacity(0.9)
        c.paint(Sh.circle(0, -6, 22), col)
        c.paint(Sh.circle(-22, 4, 16), col)
        c.paint(Sh.circle(22, 4, 17), col)
        c.paint(Sh.rect(-36, 0, 72, 18, 9), col)
    }

    // MARK: 선로

    private func drawTrack(_ ctx: GraphicsContext, _ track: TrackGeo, k: CGFloat) {
        let center = track.polyline(offset: 0)
        // 모래빛 노반
        ctx.stroke(center, with: .color(Color(hex: "#c99e66")), style: StrokeStyle(lineWidth: 62 * k, lineCap: .round, lineJoin: .round))
        ctx.stroke(center, with: .color(Color(hex: "#ecd3a3")), style: StrokeStyle(lineWidth: 54 * k, lineCap: .round, lineJoin: .round))

        // 나무 침목
        for (p, ang) in track.samples(spacing: 17 * k) {
            let c = ctx.moved(p.x, p.y).rotated(Double(ang) + .pi / 2)
            let tie = Sh.rect(-22 * k, -4.5 * k, 44 * k, 9 * k, 2.5 * k)
            c.fill(tie, with: .color(Color(hex: "#a8703c")))
            c.stroke(tie, with: .color(Color(hex: "#7d5029")), style: StrokeStyle(lineWidth: 1.4 * k))
        }

        // 레일 두 줄
        for off in [-13 * k, 13 * k] {
            let rail = track.polyline(offset: off)
            ctx.stroke(rail, with: .color(Color(hex: "#6f747c")), style: StrokeStyle(lineWidth: 6 * k, lineCap: .round, lineJoin: .round))
            ctx.stroke(rail, with: .color(Color(hex: "#d9dde2")), style: StrokeStyle(lineWidth: 2.2 * k, lineCap: .round, lineJoin: .round))
        }
    }

    private func signSpots(_ track: TrackGeo, k: CGFloat) -> [(point: CGPoint, color: Color, symbol: String)] {
        let side = 50 * max(k, 0.8)
        func spot(_ seg: Int, _ t: CGFloat, _ dx: CGFloat, _ dy: CGFloat) -> CGPoint {
            let p = track.point(seg, t)
            // 뷰 가운데 = 기둥 아래보다 (판+기둥)/2 위
            return pt(p.x + dx * k, p.y + dy * k - side * 0.68)
        }
        return [
            (spot(0, 0.45, 50, 0), Pal.blue, "magnifyingglass"),
            (spot(2, 0.80, -52, 0), Pal.pink, "paintpalette.fill"),
            (spot(3, 0.40, -48, 10), Pal.orange, "pencil"),
        ]
    }
}

// MARK: - 선로 모양 (왼쪽 아래 → 기차 밑 곧은 길 → 오른쪽에서 위로)

private struct TrackGeo {
    struct Seg { let p0, c1, c2, p1: CGPoint }

    let segs: [Seg]
    let railY: CGFloat

    init(_ s: CGSize) {
        let w = s.width
        let h = s.height
        let y = h * 0.64
        railY = y
        let a = pt(w * 0.07, h + 40)
        let b = pt(w * 0.16, y)
        let c = pt(w * 0.84, y)
        let d = pt(w * 0.962, h * 0.36)
        let e = pt(w * 0.76, -40)
        segs = [
            Seg(p0: a, c1: pt(w * 0.07, y + h * 0.12), c2: pt(w * 0.09, y), p1: b),
            Seg(p0: b, c1: pt(b.x + (c.x - b.x) / 3, y), c2: pt(b.x + (c.x - b.x) * 2 / 3, y), p1: c),
            Seg(p0: c, c1: pt(w * 0.93, y), c2: pt(w * 0.962, h * 0.52), p1: d),
            Seg(p0: d, c1: pt(w * 0.962, h * 0.14), c2: pt(w * 0.82, h * 0.06), p1: e),
        ]
    }

    func point(_ i: Int, _ t: CGFloat) -> CGPoint {
        let s = segs[i]
        let u = 1 - t
        let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
        return pt(
            a * s.p0.x + b * s.c1.x + c * s.c2.x + d * s.p1.x,
            a * s.p0.y + b * s.c1.y + c * s.c2.y + d * s.p1.y
        )
    }

    /// 촘촘한 점들 (점, 진행 방향 각도)
    private func dense() -> [(CGPoint, CGFloat)] {
        var out: [(CGPoint, CGFloat)] = []
        let steps = 80
        for i in segs.indices {
            for j in 0...steps where !(j == 0 && i > 0) {
                let t = CGFloat(j) / CGFloat(steps)
                let a = point(i, max(0, t - 0.005))
                let b = point(i, min(1, t + 0.005))
                out.append((point(i, t), atan2(b.y - a.y, b.x - a.x)))
            }
        }
        return out
    }

    /// 레일처럼 옆으로 떨어진 선
    func polyline(offset: CGFloat) -> Path {
        var p = Path()
        for (i, (q, ang)) in dense().enumerated() {
            let o = pt(q.x - sin(ang) * offset, q.y + cos(ang) * offset)
            if i == 0 { p.move(to: o) } else { p.addLine(to: o) }
        }
        return p
    }

    /// 일정 간격(길이 기준)으로 고른 점 — 침목 자리
    func samples(spacing: CGFloat) -> [(CGPoint, CGFloat)] {
        let pts = dense()
        guard var prev = pts.first?.0 else { return [] }
        var out = [pts[0]]
        var acc: CGFloat = 0
        for (q, ang) in pts.dropFirst() {
            acc += hypot(q.x - prev.x, q.y - prev.y)
            prev = q
            if acc >= spacing {
                out.append((q, ang))
                acc = 0
            }
        }
        return out
    }
}

private struct TrackSign: View {
    let color: Color
    let symbol: String
    let side: CGFloat

    var body: some View {
        VStack(spacing: 0) {
            ZStack {
                RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
                    .fill(color)
                RoundedRectangle(cornerRadius: side * 0.17, style: .continuous)
                    .strokeBorder(Color.white.opacity(0.95), lineWidth: side * 0.07)
                    .padding(side * 0.09)
                Image(systemName: symbol)
                    .font(.system(size: side * 0.4, weight: .heavy))
                    .foregroundColor(.white)
            }
            .frame(width: side, height: side)
            .overlay(
                RoundedRectangle(cornerRadius: side * 0.24, style: .continuous)
                    .stroke(Color.seekInk.opacity(0.35), lineWidth: 2)
            )
            Rectangle()
                .fill(Pal.woodDark)
                .frame(width: side * 0.12, height: side * 0.36)
        }
        .shadow(color: Color.black.opacity(0.12), radius: 3, y: 2)
    }
}

// MARK: - 기관차 (왼쪽을 보고 달려요, 태리는 운전실에서 손 흔들기)

private struct EngineCarView: View {
    let width: CGFloat
    let reduceMotion: Bool
    let paused: Bool

    private let taeri = Draw.person(Looks.taeri, .wave)
    private var height: CGFloat { width * 1.2 }

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion || paused ? 3600 : 1.0 / 20, paused: reduceMotion || paused)) { tl in
            let t = (reduceMotion || paused) ? 0.35 : tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                drawEngine(ctx, size, t: t)
            }
        }
        .frame(width: width, height: height)
        .accessibilityElement()
        .accessibilityLabel("태리가 탄 기관차")
    }

    private func drawEngine(_ ctx: GraphicsContext, _ size: CGSize, t: Double) {
        let s = size.width / 160
        // 바퀴 아래가 칸 바퀴 아래와 같은 높이 (아래에서 6pt)
        let c = ctx.moved(size.width * 0.48, size.height - 6, scale: s)

        let body = Color(hex: "#3fb6c6")
        let bodyDark = Color(hex: "#2e98a8")

        // 연기
        if !reduceMotion {
            for i in 0..<3 {
                let phase = (t * 0.8 + Double(i) * 0.45).truncatingRemainder(dividingBy: 1.35)
                let y = -128 - CGFloat(phase) * 30
                let x = -44 - CGFloat(phase) * 10 + CGFloat(sin(t * 2 + Double(i))) * 3
                c.paint(Sh.circle(x, y, 7 + CGFloat(phase) * 8), Color.white.opacity(0.75 - phase * 0.4))
            }
        } else {
            c.paint(Sh.circle(-46, -132, 10), Color.white.opacity(0.6))
        }

        // 받침
        c.blob(Sh.rect(-70, -36, 140, 12, 5), Color(hex: "#4a4340"))

        // 보일러 + 빨간 코
        c.blob(Sh.rect(-62, -80, 78, 48, 18), body)
        c.paint(Sh.rect(-42, -80, 5, 48), bodyDark)
        c.paint(Sh.rect(-20, -80, 5, 48), bodyDark)
        c.blob(Sh.rect(-76, -76, 20, 42, 9), Pal.red)
        c.blob(Sh.circle(-68, -56, 6), Pal.yellow, 1.6)
        c.blob(Sh.dome(-8, -80, 9, 10), Pal.yellow, 1.8)

        // 굴뚝
        c.blob(Sh.rect(-54, -112, 16, 34, 4), Pal.dark)
        c.blob(Sh.rect(-60, -120, 28, 10, 5), Pal.dark)

        // 운전실 (뒷벽 + 창)
        c.blob(Sh.rect(6, -128, 64, 96, 14), body)
        c.paint(Sh.rect(14, -116, 48, 46, 10), Color(hex: "#d8eefa"))
        // 지붕
        c.blob(Sh.rect(0, -140, 76, 14, 7), Pal.red)

        // 태리 — 창 안에서 손 흔들기 (다리는 아래 벽이 가려요)
        taeri.art(c.moved(37, -40, scale: 1.3), paused ? 0.4 : t)

        // 운전실 아래 벽
        c.blob(Sh.rect(6, -76, 64, 44, 10), body)
        c.paint(Sh.rect(14, -66, 48, 6, 3), bodyDark)

        // 연결 고리
        c.blob(Sh.rect(68, -44, 14, 10, 3), Pal.dark, 1.6)

        // 바퀴 + 막대
        let spin = reduceMotion || paused ? 0.2 : t * 4.5
        let front = pt(-48, -14), mid = pt(-14, -14), rear = pt(40, -20)
        drawWheel(c, at: front, r: 14, spin: spin)
        drawWheel(c, at: mid, r: 14, spin: spin)
        drawWheel(c, at: rear, r: 20, spin: spin)
        let crank = pt(CGFloat(cos(spin)) * 6, CGFloat(sin(spin)) * 6)
        c.ink(Sh.seg(front.x + crank.x, front.y + crank.y, rear.x + crank.x, rear.y + crank.y * 1.3), 3.5, Pal.grey)
    }

    private func drawWheel(_ c: GraphicsContext, at p: CGPoint, r: CGFloat, spin: Double) {
        let hub = c.moved(p.x, p.y)
        hub.blob(Sh.circle(0, 0, r), Pal.dark)
        hub.paint(Sh.circle(0, 0, r * 0.62), Color(hex: "#5a524e"))
        hub.paint(Sh.circle(0, 0, r * 0.3), Pal.grey)
        for i in 0..<4 {
            let a = spin + Double(i) * .pi / 2
            hub.ink(Sh.seg(0, 0, CGFloat(cos(a)) * r * 0.6, CGFloat(sin(a)) * r * 0.6), 2, Pal.grey)
        }
    }
}

// MARK: - 놀이 칸

private struct PlayCarView: View {
    let kind: PlayKind
    let width: CGFloat
    let height: CGFloat
    let reduceMotion: Bool
    let isLaunching: Bool
    let dimmed: Bool
    let action: () -> Void

    var body: some View {
        let wheelR = width * 0.09
        Button(action: action) {
            TimelineView(.animation(minimumInterval: reduceMotion ? 3600 : 1.0 / 20, paused: reduceMotion || dimmed || isLaunching)) { tl in
                let t = reduceMotion ? 0.0 : tl.date.timeIntervalSinceReferenceDate
                ZStack {
                    CarChassis(
                        color: kind.color,
                        shade: kind.shade,
                        width: width,
                        height: height,
                        t: t,
                        spinning: !reduceMotion && !dimmed && !isLaunching,
                        highlighted: isLaunching
                    )

                    VStack(spacing: height * 0.04) {
                        ZStack {
                            Circle().fill(Color.white.opacity(0.97))
                            if let name = kind.tileImage {
                                Image(name)
                                    .resizable()
                                    .interpolation(.high)
                                    .scaledToFit()
                                    .padding(width * 0.07)
                                    .accessibilityHidden(true)
                            } else {
                                Image(systemName: kind.symbol)
                                    .font(.system(size: width * 0.2, weight: .bold))
                                    .foregroundColor(kind.color)
                            }
                        }
                        .frame(width: width * 0.4, height: width * 0.4)

                        Text(kind.title)
                            .font(.system(size: width * 0.12, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: kind.shade.opacity(0.6), radius: 0, y: 1.5)
                            .minimumScaleFactor(0.6)
                            .lineLimit(1)
                            .padding(.horizontal, width * 0.08)
                    }
                    .padding(.bottom, 6 + wheelR * 1.3 + 6)
                }
                .frame(width: width, height: height)
                .opacity(dimmed ? 0.55 : 1)
            }
        }
        .buttonStyle(TrainCarButtonStyle())
        .disabled(dimmed || isLaunching)
        .accessibilityLabel(kind.title)
        .accessibilityHint(kind.subtitle)
        .accessibilityAddTraits(.isButton)
        .contentShape(Rectangle())
    }
}

private struct FutureCarView: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        let wheelR = width * 0.1
        ZStack {
            Canvas { ctx, size in
                let body = CGRect(x: 4, y: 4, width: size.width - 8, height: size.height - 6 - wheelR * 1.3 - 4)
                let shape = Path(roundedRect: body, cornerRadius: 20, style: .continuous)
                ctx.fill(shape, with: .color(Color.white.opacity(0.32)))
                ctx.stroke(shape, with: .color(Color.white.opacity(0.9)), style: StrokeStyle(lineWidth: 4))
                let inner = Path(roundedRect: body.insetBy(dx: 9, dy: 9), cornerRadius: 13, style: .continuous)
                ctx.stroke(inner, with: .color(Color.white.opacity(0.55)), style: StrokeStyle(lineWidth: 2.5))
                for x in [size.width * 0.26, size.width * 0.74] {
                    let ring = Sh.circle(x, size.height - 6 - wheelR, wheelR)
                    ctx.fill(ring, with: .color(Color.white.opacity(0.3)))
                    ctx.stroke(ring, with: .color(Color.white.opacity(0.9)), style: StrokeStyle(lineWidth: 3.5))
                    ctx.stroke(Sh.circle(x, size.height - 6 - wheelR, wheelR * 0.4), with: .color(Color.white.opacity(0.8)), style: StrokeStyle(lineWidth: 2.5))
                }
            }
            Image(systemName: "plus")
                .font(.system(size: width * 0.3, weight: .heavy))
                .foregroundColor(Color.white.opacity(0.95))
                .padding(.bottom, 6 + wheelR * 1.3)
        }
        .frame(width: width, height: height)
    }
}

private struct CarChassis: View {
    let color: Color
    let shade: Color
    let width: CGFloat
    let height: CGFloat
    let t: Double
    let spinning: Bool
    let highlighted: Bool

    var body: some View {
        Canvas { ctx, size in
            let wheelR = size.width * 0.09
            let bob: CGFloat = spinning ? CGFloat(sin(t * 9)) * 1.0 : 0
            let c = ctx.moved(0, bob)

            let body = CGRect(x: 4, y: 4, width: size.width - 8, height: size.height - 6 - wheelR * 1.3 - 4)
            let shape = Path(roundedRect: body, cornerRadius: 20, style: .continuous)

            // 연결 고리
            c.blob(Sh.rect(-4, body.maxY - 22, 12, 10, 3), Pal.dark, 1.3)
            c.blob(Sh.rect(size.width - 8, body.maxY - 22, 12, 10, 3), Pal.dark, 1.3)

            c.fill(shape, with: .color(color))
            c.stroke(shape, with: .color(Color.seekInk.opacity(0.3)), style: StrokeStyle(lineWidth: 2.5, lineJoin: .round))
            // 안쪽 테두리 판
            c.stroke(
                Path(roundedRect: body.insetBy(dx: 8, dy: 8), cornerRadius: 14, style: .continuous),
                with: .color(shade.opacity(0.75)),
                style: StrokeStyle(lineWidth: 3)
            )
            // 지붕 하이라이트
            c.fill(
                Path(roundedRect: CGRect(x: 16, y: 12, width: size.width - 32, height: 6), cornerRadius: 3, style: .continuous),
                with: .color(Color.white.opacity(0.22))
            )

            drawWheel(ctx, at: pt(size.width * 0.26, size.height - 6 - wheelR), r: wheelR)
            drawWheel(ctx, at: pt(size.width * 0.74, size.height - 6 - wheelR), r: wheelR)

            if highlighted {
                c.stroke(
                    Path(roundedRect: body.insetBy(dx: -3, dy: -3), cornerRadius: 22, style: .continuous),
                    with: .color(Color.white.opacity(0.95)),
                    style: StrokeStyle(lineWidth: 4)
                )
            }
        }
        .frame(width: width, height: height)
    }

    private func drawWheel(_ ctx: GraphicsContext, at p: CGPoint, r: CGFloat) {
        let hub = ctx.moved(p.x, p.y)
        hub.blob(Sh.circle(0, 0, r), Pal.dark)
        hub.paint(Sh.circle(0, 0, r * 0.62), Color(hex: "#5a524e"))
        hub.paint(Sh.circle(0, 0, r * 0.3), Pal.grey)
        let spin = spinning ? t * 4.5 : 0.15
        for i in 0..<4 {
            let a = spin + Double(i) * .pi / 2
            hub.ink(Sh.seg(0, 0, CGFloat(cos(a)) * r * 0.6, CGFloat(sin(a)) * r * 0.6), 2, Pal.grey)
        }
    }
}

private struct TrainCarButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .offset(y: configuration.isPressed ? 3 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.62), value: configuration.isPressed)
    }
}

/// 깔개 밖 베이지 영역의 구름·별
private struct OuterBeigeDecor: View {
    let size: CGSize
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 3600 : 1.0 / 12, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0.0 : tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, canvasSize in
                func cloud(_ x: CGFloat, _ y: CGFloat, _ s: CGFloat, _ phase: Double) {
                    let bob = reduceMotion ? 0 : CGFloat(sin(t * 0.6 + phase)) * 2.5
                    let c = ctx.moved(x, y + bob, scale: s)
                    c.paint(Sh.oval(0, 0, 48, 20), Color.white.opacity(0.9))
                    c.paint(Sh.oval(-30, 4, 28, 14), Color.white.opacity(0.88))
                    c.paint(Sh.oval(28, 5, 24, 12), Color.white.opacity(0.88))
                }
                cloud(canvasSize.width * 0.08, canvasSize.height * 0.08, 0.85, 0)
                cloud(canvasSize.width * 0.92, canvasSize.height * 0.10, 1.0, 1)
                cloud(canvasSize.width * 0.12, canvasSize.height * 0.94, 0.9, 2)
                cloud(canvasSize.width * 0.90, canvasSize.height * 0.92, 1.05, 0.7)

                var r = SeededRNG(seed: 3)
                let cols = [Pal.pink, Pal.yellow, Pal.blue]
                for i in 0..<10 {
                    let x = r.r(16, canvasSize.width - 16)
                    let y = r.chance(0.5) ? r.r(10, canvasSize.height * 0.12) : r.r(canvasSize.height * 0.88, canvasSize.height - 10)
                    let s = r.r(6, 11)
                    ctx.fill(Sh.star(x, y, s, s * 0.45), with: .color(cols[i % 3].opacity(0.4)))
                }
            }
        }
    }
}
