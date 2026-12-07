import SwiftUI

// MARK: - 기차 홈 (시안 D: 플레이매트 지도형)

struct TrainHomeView: View {
    let open: (PlayKind) -> Void
    var forceWide: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var launching: PlayKind?
    @State private var pathProgress: CGFloat = 0.42 // 선로 위 기차 위치 (0...1)

    private let plays = PlayKind.allCases

    var body: some View {
        GeometryReader { geo in
            let wide = forceWide || geo.size.width >= geo.size.height
            let pad: CGFloat = wide ? 28 : 22
            let headerH: CGFloat = wide ? 96 : 120

            ZStack {
                Color(hex: "#f3e6d2").ignoresSafeArea()

                // 베이지 테두리 쪽 구름·별 (목업처럼 깔개 밖도 채움)
                OuterBeigeDecor(size: geo.size, reduceMotion: reduceMotion)
                    .ignoresSafeArea()
                    .allowsHitTesting(false)

                VStack(spacing: 0) {
                    header
                        .frame(height: headerH)
                        .padding(.top, wide ? 8 : 12)

                    playmat(size: CGSize(
                        width: geo.size.width - pad * 2,
                        height: max(220, geo.size.height - headerH - pad * 2 - (wide ? 12 : 28))
                    ), wide: wide)
                    .padding(.horizontal, pad)
                    .padding(.bottom, pad)
                }
            }
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 5.5).repeatForever(autoreverses: true)) {
                    pathProgress = 0.58
                }
            }
            .accessibilityElement(children: .contain)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            (Text("태리").foregroundColor(.crayon) + Text("의 놀이터").foregroundColor(.ink))
                .font(.system(size: 52, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text("무엇을 하고 놀까?")
                .font(.system(size: 22, weight: .bold, design: .rounded))
                .foregroundColor(.soft)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func playmat(size: CGSize, wide: Bool) -> some View {
        let carW: CGFloat = wide ? 168 : 148
        let carH: CGFloat = wide ? 148 : 132
        let engineW: CGFloat = wide ? 150 : 132
        let trainY = size.height * (wide ? 0.52 : 0.50)

        return ZStack {
            // 초록 깔개
            RoundedRectangle(cornerRadius: wide ? 48 : 40, style: .continuous)
                .fill(Color(hex: "#8fbf5a"))
                .overlay(
                    RoundedRectangle(cornerRadius: wide ? 48 : 40, style: .continuous)
                        .stroke(Color(hex: "#6f9a3f").opacity(0.55), lineWidth: 5)
                )
                .shadow(color: Color.black.opacity(0.08), radius: 10, y: 6)

            // 장식 + 선로 (터치 없음)
            TimelineView(.animation(minimumInterval: reduceMotion ? 3600 : 1.0 / 20, paused: reduceMotion)) { tl in
                let t = reduceMotion ? 0.0 : tl.date.timeIntervalSinceReferenceDate
                Canvas { ctx, canvasSize in
                    drawMatDecor(ctx, canvasSize, t: t)
                    drawTrack(ctx, canvasSize)
                    drawSigns(ctx, canvasSize)
                }
            }
            .allowsHitTesting(false)
            .clipShape(RoundedRectangle(cornerRadius: wide ? 48 : 40, style: .continuous))

            // 기차 (선로 중앙 부근)
            trainRow(carW: carW, carH: carH, engineW: engineW, wide: wide)
                .position(
                    x: size.width * (0.50 + (reduceMotion ? 0 : (pathProgress - 0.5) * 0.12)),
                    y: trainY + (reduceMotion ? 0 : sin(Double(pathProgress) * .pi * 2) * 2)
                )
                .animation(reduceMotion ? nil : .easeInOut(duration: 0.35), value: launching != nil)
        }
        .frame(width: size.width, height: size.height)
    }

    private func trainRow(carW: CGFloat, carH: CGFloat, engineW: CGFloat, wide: Bool) -> some View {
        HStack(alignment: .bottom, spacing: wide ? 10 : 8) {
            EngineCarView(
                width: engineW,
                height: carH * 0.92,
                reduceMotion: reduceMotion,
                paused: launching != nil
            )
            .accessibilityLabel("태리가 탄 기관차")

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
            FutureCarView(width: carW * 0.72, height: carH * 0.78)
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
        var r = SeededRNG(seed: 21)

        // 풀 얼룩
        for _ in 0..<18 {
            let x = r.r(30, size.width - 30)
            let y = r.r(40, size.height - 40)
            let rx = r.r(28, 70)
            let ry = r.r(16, 36)
            ctx.paint(Sh.oval(x, y, rx, ry), Color(hex: "#7aad48").opacity(0.35))
        }

        // 꽃
        for i in 0..<26 {
            let x = r.r(24, size.width - 24)
            let y = r.r(50, size.height - 30)
            let col = [Pal.pink, Pal.yellow, .white, Color(hex: "#f7a1c4")][i % 4]
            ctx.paint(Sh.circle(x, y, 3.2), col.opacity(0.9))
            ctx.paint(Sh.circle(x, y, 1.4), Pal.yellow.opacity(0.9))
        }

        // 별
        let starCols = [Pal.pink, Pal.yellow, Pal.blue, Color(hex: "#f7d56a"), Color(hex: "#c9b6ff")]
        for i in 0..<16 {
            let x = r.r(20, size.width - 20)
            let y = r.r(24, size.height * 0.55)
            let s = r.r(7, 14)
            ctx.fill(Sh.star(x, y, s, s * 0.45), with: .color(starCols[i % starCols.count].opacity(0.55)))
        }

        // 구름 (깔개 안)
        drawCloud(ctx, at: pt(size.width * 0.14, size.height * 0.16), scale: 1.0, t: t)
        drawCloud(ctx, at: pt(size.width * 0.78, size.height * 0.12), scale: 1.15, t: t + 1)
        drawCloud(ctx, at: pt(size.width * 0.55, size.height * 0.22), scale: 0.75, t: t + 2)
        drawCloud(ctx, at: pt(size.width * 0.88, size.height * 0.38), scale: 0.7, t: t + 0.5)

        // 나무 몇 그루
        drawTree(ctx, at: pt(size.width * 0.12, size.height * 0.72), h: 54)
        drawTree(ctx, at: pt(size.width * 0.22, size.height * 0.82), h: 42)
        drawTree(ctx, at: pt(size.width * 0.86, size.height * 0.70), h: 48)
        drawTree(ctx, at: pt(size.width * 0.74, size.height * 0.84), h: 38)

        // 작은 집·텐트
        drawCabin(ctx, at: pt(size.width * 0.18, size.height * 0.38))
        drawTent(ctx, at: pt(size.width * 0.82, size.height * 0.58))

        // 바깥 베이지에도 보이는 느낌의 코너 구름은 깔개 가장자리
        drawCloud(ctx, at: pt(size.width * 0.08, size.height * 0.92), scale: 0.9, t: t)
        drawCloud(ctx, at: pt(size.width * 0.92, size.height * 0.90), scale: 1.0, t: t + 1.2)
    }

    private func drawCloud(_ ctx: GraphicsContext, at p: CGPoint, scale: CGFloat, t: Double) {
        let bob = reduceMotion ? 0 : CGFloat(sin(t * 0.7)) * 3
        let c = ctx.moved(p.x, p.y + bob, scale: scale)
        c.paint(Sh.oval(0, 0, 42, 18), Color.white.opacity(0.92))
        c.paint(Sh.oval(-28, 4, 26, 14), Color.white.opacity(0.9))
        c.paint(Sh.oval(26, 5, 22, 12), Color.white.opacity(0.9))
    }

    private func drawTree(_ ctx: GraphicsContext, at p: CGPoint, h: CGFloat) {
        let c = ctx.moved(p.x, p.y)
        c.paint(Sh.rect(-5, -h * 0.28, 10, h * 0.28, 2), Pal.trunk)
        c.blob(Sh.circle(0, -h * 0.48, h * 0.26), Pal.leaf, 1.5)
        c.blob(Sh.circle(-12, -h * 0.36, h * 0.18), Pal.leafDark, 1.3)
        c.blob(Sh.circle(12, -h * 0.36, h * 0.18), Pal.leafLight, 1.3)
    }

    private func drawCabin(_ ctx: GraphicsContext, at p: CGPoint) {
        let c = ctx.moved(p.x, p.y, scale: 0.95)
        c.blob(Sh.rect(-28, -34, 56, 34, 4), Color(hex: "#e8c27a"))
        c.blob(Sh.poly([pt(-34, -34), pt(0, -58), pt(34, -34)]), Pal.red)
        c.blob(Sh.rect(-8, -22, 16, 20, 3), Pal.woodDark)
        c.paint(Sh.circle(14, -22, 5), Color(hex: "#d8eefa"))
    }

    private func drawTent(_ ctx: GraphicsContext, at p: CGPoint) {
        let c = ctx.moved(p.x, p.y, scale: 0.9)
        c.blob(Sh.poly([pt(-30, 0), pt(0, -48), pt(30, 0)]), Color(hex: "#f28c28"))
        c.paint(Sh.poly([pt(-8, 0), pt(0, -48), pt(8, 0)]), Color(hex: "#fff4dc").opacity(0.85))
    }

    // MARK: S자 선로

    private func trackPath(_ size: CGSize) -> Path {
        var p = Path()
        let w = size.width
        let h = size.height
        // 목업처럼 왼쪽 아래 → 중앙 → 오른쪽 위 S자
        p.move(to: pt(w * 0.04, h * 0.82))
        p.addCurve(
            to: pt(w * 0.38, h * 0.48),
            control1: pt(w * 0.16, h * 0.82),
            control2: pt(w * 0.22, h * 0.48)
        )
        p.addCurve(
            to: pt(w * 0.96, h * 0.18),
            control1: pt(w * 0.58, h * 0.48),
            control2: pt(w * 0.74, h * 0.18)
        )
        return p
    }

    private func drawTrack(_ ctx: GraphicsContext, _ size: CGSize) {
        let path = trackPath(size)
        // 침목
        let steps = 36
        for i in 0...steps {
            let prog = CGFloat(i) / CGFloat(steps)
            if let p = pointOnTrack(size, progress: prog),
               let ang = angleOnTrack(size, progress: prog) {
                var c = ctx
                c.translateBy(x: p.x, y: p.y)
                c.rotate(by: .radians(ang + .pi / 2))
                c.fill(Sh.rect(-14, -4, 28, 8, 2), with: .color(Color(hex: "#d4a574")))
            }
        }
        // 레일 바탕(나무) + 철로
        ctx.stroke(path, with: .color(Color(hex: "#b8895a")), style: StrokeStyle(lineWidth: 18, lineCap: .round, lineJoin: .round))
        ctx.stroke(path, with: .color(Color(hex: "#e6d2b5")), style: StrokeStyle(lineWidth: 11, lineCap: .round, lineJoin: .round))
        ctx.stroke(path, with: .color(Color(hex: "#9aa0a8")), style: StrokeStyle(lineWidth: 3.5, lineCap: .round, lineJoin: .round))
    }

    private func drawSigns(_ ctx: GraphicsContext, _ size: CGSize) {
        let spots: [(CGFloat, Color, String)] = [
            (0.18, Pal.blue, "magnifyingglass"),
            (0.48, Pal.orange, "paintpalette.fill"),
            (0.78, Pal.pink, "pencil"),
        ]
        for (prog, col, _) in spots {
            guard let p = pointOnTrack(size, progress: prog) else { continue }
            let c = ctx.moved(p.x, p.y - 28)
            c.paint(Sh.rect(-2, 0, 4, 22, 1), Pal.woodDark)
            c.blob(Sh.rect(-14, -18, 28, 24, 6), col)
            c.paint(Sh.circle(0, -6, 6), Color.white.opacity(0.9))
        }
    }

    private func pointOnTrack(_ size: CGSize, progress: CGFloat) -> CGPoint? {
        let path = trackPath(size)
        let clamped = min(1, max(0, progress))
        return path.trimmedPath(from: 0, to: max(0.001, clamped)).currentPoint
            ?? path.boundingRect.origin
    }

    private func angleOnTrack(_ size: CGSize, progress: CGFloat) -> Double? {
        let a = pointOnTrack(size, progress: max(0, progress - 0.01))
        let b = pointOnTrack(size, progress: min(1, progress + 0.01))
        guard let a, let b else { return nil }
        return atan2(Double(b.y - a.y), Double(b.x - a.x))
    }
}

// MARK: - 기관차 (시안 D 모양)

private struct EngineCarView: View {
    let width: CGFloat
    let height: CGFloat
    let reduceMotion: Bool
    let paused: Bool

    private let taeri = Draw.person(Looks.taeri, .wave)

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion || paused ? 3600 : 1.0 / 20, paused: reduceMotion || paused)) { tl in
            let t = (reduceMotion || paused) ? 0.35 : tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                drawEngine(ctx, size, t: t)
            }
            .frame(width: width, height: height + 28)
        }
        .frame(width: width, height: height + 28, alignment: .bottom)
        .accessibilityElement()
        .accessibilityLabel("태리가 탄 기관차")
    }

    private func drawEngine(_ ctx: GraphicsContext, _ size: CGSize, t: Double) {
        let s = min(size.width / 140, size.height / 130)
        let c = ctx.moved(size.width * 0.48, size.height * 0.88, scale: s)

        // 연기
        if !reduceMotion {
            for i in 0..<3 {
                let phase = (t * 0.85 + Double(i) * 0.4).truncatingRemainder(dividingBy: 1.3)
                let y = -118 - CGFloat(phase) * 34
                let x = -30 + CGFloat(sin(t * 2 + Double(i))) * 5
                c.paint(Sh.circle(x, y, 7 + CGFloat(phase) * 8), Color.white.opacity(0.55 - phase * 0.28))
            }
        } else {
            c.paint(Sh.circle(-28, -128, 10), Color.white.opacity(0.5))
        }

        let body = Color(hex: "#3fb6c6")
        // 보일러
        c.blob(Sh.rect(-48, -62, 88, 40, 14), body)
        // 빨간 앞면
        c.blob(Sh.rect(28, -62, 22, 40, 8), Pal.red)
        c.blob(Sh.circle(48, -42, 7), Pal.yellow, 1.5)
        // 운전실
        c.blob(Sh.rect(-52, -96, 44, 44, 10), body)
        c.blob(Sh.rect(-46, -90, 28, 22, 5), Color(hex: "#d8eefa"), 1.5)
        // 지붕
        c.blob(Sh.rect(-56, -104, 52, 12, 5), Pal.red)
        // 굴뚝
        c.blob(Sh.rect(-28, -118, 14, 26, 3), Pal.dark)
        c.blob(Sh.rect(-32, -122, 22, 8, 3), Pal.dark)

        drawWheel(c, at: pt(-30, -14), t: t)
        drawWheel(c, at: pt(2, -14), t: t)
        drawWheel(c, at: pt(30, -14), t: t, small: true)

        c.blob(Sh.rect(46, -36, 12, 10, 3), Pal.dark, 1.4)

        // 태리 — 운전실에서 손 흔들기
        taeri.art(c.moved(-34, -58, scale: 1.15), paused ? 0.4 : t)
    }

    private func drawWheel(_ c: GraphicsContext, at p: CGPoint, t: Double, small: Bool = false) {
        let r: CGFloat = small ? 10 : 13
        let hub = c.moved(p.x, p.y)
        hub.blob(Sh.circle(0, 0, r), Pal.dark)
        hub.paint(Sh.circle(0, 0, r * 0.42), Pal.grey)
        let spin = reduceMotion || paused ? 0.2 : t * 4.5
        for i in 0..<4 {
            let a = spin + Double(i) * .pi / 2
            hub.ink(Sh.seg(0, 0, CGFloat(cos(a)) * r * 0.7, CGFloat(sin(a)) * r * 0.7), 2, Pal.grey)
        }
    }
}

// MARK: - 놀이 칸 (목업형 짧은 왜건)

private struct PlayCarView: View {
    let kind: PlayKind
    let width: CGFloat
    let height: CGFloat
    let reduceMotion: Bool
    let isLaunching: Bool
    let dimmed: Bool
    let action: () -> Void

    var body: some View {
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

                    VStack(spacing: 8) {
                        ZStack {
                            Circle().fill(Color.white.opacity(0.95))
                            if let name = kind.tileImage {
                                Image(name)
                                    .resizable()
                                    .interpolation(.high)
                                    .scaledToFit()
                                    .padding(12)
                                    .accessibilityHidden(true)
                            } else {
                                Image(systemName: kind.symbol)
                                    .font(.system(size: 34, weight: .bold))
                                    .foregroundColor(kind.color)
                            }
                        }
                        .frame(width: width * 0.48, height: width * 0.48)

                        Text(kind.title)
                            .font(.system(size: 20, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .minimumScaleFactor(0.7)
                            .lineLimit(1)
                            .padding(.horizontal, 6)
                    }
                    .padding(.bottom, 22)
                    .padding(.top, 10)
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
        // 큰 터치 영역 유지
        .frame(minWidth: max(width, 120), minHeight: max(height, 120))
        .contentShape(Rectangle())
    }
}

private struct FutureCarView: View {
    let width: CGFloat
    let height: CGFloat

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(style: StrokeStyle(lineWidth: 3, dash: [8, 6]))
                .foregroundColor(Color.white.opacity(0.85))
                .background(
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .fill(Color.white.opacity(0.22))
                )
            Text("+")
                .font(.system(size: 44, weight: .heavy, design: .rounded))
                .foregroundColor(Color.white.opacity(0.9))
        }
        .frame(width: width, height: height * 0.78)
        .padding(.bottom, 10)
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
            let bob: CGFloat = spinning ? CGFloat(sin(t * 9)) * 1.0 : 0
            let c = ctx.moved(0, bob)

            c.paint(Sh.rect(8, size.height - 16, size.width - 16, 8, 4), shade.opacity(0.45))

            let body = CGRect(x: 4, y: 6, width: size.width - 8, height: size.height - 28)
            c.fill(Path(roundedRect: body, cornerRadius: 22, style: .continuous), with: .color(color))
            c.stroke(
                Path(roundedRect: body, cornerRadius: 22, style: .continuous),
                with: .color(Color.seekInk.opacity(0.28)),
                style: StrokeStyle(lineWidth: 2.5, lineJoin: .round)
            )
            // 지붕 하이라이트
            c.fill(
                Path(roundedRect: CGRect(x: 14, y: 12, width: size.width - 28, height: 12), cornerRadius: 6, style: .continuous),
                with: .color(Color.white.opacity(0.18))
            )

            c.blob(Sh.rect(-2, size.height * 0.52, 10, 12, 3), Pal.dark, 1.3)
            c.blob(Sh.rect(size.width - 8, size.height * 0.52, 10, 12, 3), Pal.dark, 1.3)

            drawWheel(ctx, at: pt(28, size.height - 18), t: t, spinning: spinning)
            drawWheel(ctx, at: pt(size.width - 28, size.height - 18), t: t, spinning: spinning)

            if highlighted {
                c.stroke(
                    Path(roundedRect: body.insetBy(dx: -3, dy: -3), cornerRadius: 24, style: .continuous),
                    with: .color(Color.white.opacity(0.9)),
                    style: StrokeStyle(lineWidth: 4)
                )
            }
        }
        .frame(width: width, height: height)
    }

    private func drawWheel(_ ctx: GraphicsContext, at p: CGPoint, t: Double, spinning: Bool) {
        let hub = ctx.moved(p.x, p.y)
        hub.blob(Sh.circle(0, 0, 12), Pal.dark)
        hub.paint(Sh.circle(0, 0, 5), Pal.grey)
        let spin = spinning ? t * 4.5 : 0.15
        for i in 0..<4 {
            let a = spin + Double(i) * .pi / 2
            hub.ink(Sh.seg(0, 0, CGFloat(cos(a)) * 8, CGFloat(sin(a)) * 8), 2, Pal.grey)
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
