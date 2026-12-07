import SwiftUI

// MARK: - 기차 홈 (시안 A: 가로 패럴랙스 열차)

/// 스크롤 위치 → 패럴랙스에 쓰는 Preference
private struct TrainScrollXKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = nextValue() }
}

struct TrainHomeView: View {
    let open: (PlayKind) -> Void
    var forceWide: Bool = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var scrollX: CGFloat = 0
    @State private var launching: PlayKind?
    @State private var bounceTick: Int = 0

    var body: some View {
        GeometryReader { geo in
            let wide = forceWide || geo.size.width >= geo.size.height
            let carW: CGFloat = wide ? 300 : 260
            let carH: CGFloat = wide ? 280 : 250
            // 기관차는 칸보다 조금 좁되, 태리가 잘 보이도록 높이는 맞춤
            let engineW: CGFloat = wide ? 280 : 240

            ZStack {
                Color(hex: "#f4e6cf").ignoresSafeArea()

                TrainSkyParallax(
                    scrollX: scrollX,
                    size: geo.size,
                    reduceMotion: reduceMotion
                )
                .ignoresSafeArea()
                .allowsHitTesting(false)

                VStack(spacing: wide ? 12 : 18) {
                    header
                        .padding(.top, wide ? 12 : 20)

                    Spacer(minLength: 0)

                    trainStrip(
                        geo: geo,
                        carW: carW,
                        carH: carH,
                        engineW: engineW,
                        wide: wide
                    )
                    .frame(height: carH + 110)

                    Text(launching == nil ? "칸을 눌러 타요 · 옆으로 밀어서 보기" : "출발!")
                        .font(.system(size: wide ? 20 : 18, weight: .bold, design: .rounded))
                        .foregroundColor(.soft)
                        .padding(.bottom, wide ? 18 : 24)
                        .accessibilityHidden(true)
                }
            }
            .accessibilityElement(children: .contain)
        }
    }

    private var header: some View {
        VStack(spacing: 6) {
            (Text("태리").foregroundColor(.crayon) + Text("의 놀이터").foregroundColor(.ink))
                .font(.system(size: 56, weight: .heavy, design: .rounded))
                .minimumScaleFactor(0.7)
                .lineLimit(1)
            Text("무엇을 하고 놀까?")
                .font(.system(size: 24, weight: .bold, design: .rounded))
                .foregroundColor(.soft)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private func trainStrip(
        geo: GeometryProxy,
        carW: CGFloat,
        carH: CGFloat,
        engineW: CGFloat,
        wide: Bool
    ) -> some View {
        let spacing: CGFloat = wide ? 18 : 14
        let pad = max(24, (geo.size.width - carW) * 0.08)

        return ScrollView(.horizontal, showsIndicators: false) {
            HStack(alignment: .bottom, spacing: spacing) {
                EngineCarView(
                    width: engineW,
                    height: carH,
                    reduceMotion: reduceMotion,
                    paused: launching != nil
                )
                .accessibilityLabel("태리가 탄 기관차")
                .accessibilityHidden(false)

                ForEach(PlayKind.allCases) { kind in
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
            }
            // 기관차 위 태리·연기가 ScrollView에 잘리지 않게
            .padding(.top, 44)
            .padding(.horizontal, pad)
            .padding(.bottom, 8)
            .background(alignment: .bottom) {
                TrackRails(widthHint: geo.size.width * 3)
                    .frame(height: 28)
                    .offset(y: 6)
                    .allowsHitTesting(false)
            }
            .background(
                GeometryReader { inner in
                    Color.clear.preference(
                        key: TrainScrollXKey.self,
                        value: -inner.frame(in: .named("trainScroll")).minX
                    )
                }
            )
        }
        .coordinateSpace(name: "trainScroll")
        .onPreferenceChange(TrainScrollXKey.self) { scrollX = $0 }
        // 스크롤 관성 자체는 ScrollView가 담당. 정차 연출 때는 살짝 흔들림.
        .offset(y: launching != nil && !reduceMotion ? (bounceTick % 2 == 0 ? -2 : 2) : 0)
    }

    private func launch(_ kind: PlayKind) {
        guard launching == nil else { return }
        launching = kind
        let settle = reduceMotion ? 0.05 : 0.38
        if !reduceMotion {
            // 짧은 “정차” 흔들림
            bounceTick = 0
            withAnimation(.easeInOut(duration: 0.08).repeatCount(4, autoreverses: true)) {
                bounceTick = 4
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + settle) {
            open(kind)
            // 다시 홈으로 돌아올 때를 위해 상태는 RootView 전환 후 자연스럽게 리셋되지만,
            // 즉시 리셋하면 전환 중 깜빡일 수 있어 살짝 뒤에 비움
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                launching = nil
                bounceTick = 0
            }
        }
    }
}

// MARK: - 패럴랙스 하늘·언덕

private struct TrainSkyParallax: View {
    let scrollX: CGFloat
    let size: CGSize
    let reduceMotion: Bool

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 3600 : 1.0 / 24, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0.0 : tl.date.timeIntervalSinceReferenceDate
            Canvas { ctx, canvasSize in
                // 하늘 그라데이션 느낌
                ctx.fill(
                    Path(CGRect(origin: .zero, size: canvasSize)),
                    with: .linearGradient(
                        Gradient(colors: [Color(hex: "#d9eef8"), Color(hex: "#f4e6cf")]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: canvasSize.height * 0.72)
                    )
                )

                drawClouds(ctx, canvasSize, t: t, parallax: scrollX * 0.18)
                drawHills(ctx, canvasSize, parallax: scrollX * 0.38, far: true)
                drawHills(ctx, canvasSize, parallax: scrollX * 0.58, far: false)
                drawTrees(ctx, canvasSize, parallax: scrollX * 0.72, t: t)
                drawDecorDots(ctx, canvasSize, parallax: scrollX * 0.25)
            }
        }
    }

    private func drawClouds(_ ctx: GraphicsContext, _ size: CGSize, t: Double, parallax: CGFloat) {
        var r = SeededRNG(seed: 11)
        let period = size.width + 220
        for i in 0..<7 {
            let base = r.r(0, period)
            let y = r.r(size.height * 0.06, size.height * 0.32)
            let s = r.r(0.7, 1.35)
            let drift = reduceMotion ? 0 : CGFloat(t * (8 + Double(i % 3) * 3))
            var x = (base - parallax * 0.5 - drift).truncatingRemainder(dividingBy: period)
            if x < -120 { x += period }
            let c = ctx.moved(x, y, scale: s)
            c.paint(Sh.oval(0, 0, 46, 18), Color.white.opacity(0.85))
            c.paint(Sh.oval(-28, 4, 28, 14), Color.white.opacity(0.8))
            c.paint(Sh.oval(26, 6, 24, 12), Color.white.opacity(0.8))
        }
    }

    private func drawHills(_ ctx: GraphicsContext, _ size: CGSize, parallax: CGFloat, far: Bool) {
        let y0 = size.height * (far ? 0.58 : 0.66)
        let amp = size.height * (far ? 0.10 : 0.14)
        let col = far ? Pal.grass.opacity(0.55) : Pal.grassDark.opacity(0.7)
        let period = size.width * 1.4
        let shift = (-parallax).truncatingRemainder(dividingBy: period)
        for k in -1...2 {
            let ox = CGFloat(k) * period + shift
            var p = Path()
            p.move(to: pt(ox - 40, size.height))
            p.addLine(to: pt(ox - 40, y0 + amp * 0.4))
            for i in 0...12 {
                let x = ox + CGFloat(i) / 12 * period
                let y = y0 + sin(Double(i) * 0.9 + (far ? 0.4 : 1.2)) * amp
                p.addLine(to: pt(x, y))
            }
            p.addLine(to: pt(ox + period + 40, size.height))
            p.closeSubpath()
            ctx.fill(p, with: .color(col))
        }
    }

    private func drawTrees(_ ctx: GraphicsContext, _ size: CGSize, parallax: CGFloat, t: Double) {
        var r = SeededRNG(seed: 42)
        let period = size.width + 160
        let ground = size.height * 0.78
        for i in 0..<9 {
            let base = r.r(0, period)
            var x = (base - parallax).truncatingRemainder(dividingBy: period)
            if x < -40 { x += period }
            let h = r.r(36, 64)
            let sway = reduceMotion ? 0 : sin(t * 1.4 + Double(i)) * 1.5
            let c = ctx.moved(x + sway, ground)
            c.paint(Sh.rect(-4, -h * 0.35, 8, h * 0.35, 2), Pal.trunk)
            c.blob(Sh.circle(0, -h * 0.55, h * 0.28), Pal.leaf, 1.6)
            c.blob(Sh.circle(-10, -h * 0.42, h * 0.2), Pal.leafDark, 1.4)
            c.blob(Sh.circle(10, -h * 0.42, h * 0.2), Pal.leafLight, 1.4)
        }
    }

    private func drawDecorDots(_ ctx: GraphicsContext, _ size: CGSize, parallax: CGFloat) {
        var r = SeededRNG(seed: 7)
        let colors = GameStore.pencils.map { Color(hex: $0.hex) }
        let period = size.width + 80
        for i in 0..<22 {
            let base = r.r(0, period)
            let y = r.r(size.height * 0.08, size.height * 0.55)
            let s = r.r(7, 16)
            var x = (base - parallax * 0.3).truncatingRemainder(dividingBy: period)
            if x < -20 { x += period }
            let c = colors[i % colors.count].opacity(0.28)
            if i % 3 == 0 {
                ctx.fill(Sh.star(x, y, s, s * 0.45), with: .color(c))
            } else {
                ctx.fill(Sh.circle(x, y, s * 0.45), with: .color(c))
            }
        }
    }
}

// MARK: - 선로

private struct TrackRails: View {
    let widthHint: CGFloat

    var body: some View {
        Canvas { ctx, size in
            let y = size.height * 0.35
            ctx.fill(Sh.rect(0, y - 2, size.width, 10, 2), with: .color(Pal.dirt.opacity(0.85)))
            ctx.stroke(
                Sh.seg(0, y, size.width, y),
                with: .color(Pal.woodDark),
                style: StrokeStyle(lineWidth: 3, lineCap: .round)
            )
            ctx.stroke(
                Sh.seg(0, y + 8, size.width, y + 8),
                with: .color(Pal.woodDark),
                style: StrokeStyle(lineWidth: 3, lineCap: .round)
            )
            var x: CGFloat = 0
            while x < size.width {
                ctx.stroke(
                    Sh.seg(x, y - 2, x, y + 10),
                    with: .color(Pal.wood.opacity(0.9)),
                    style: StrokeStyle(lineWidth: 4, lineCap: .round)
                )
                x += 28
            }
        }
        .frame(minWidth: widthHint)
    }
}

// MARK: - 기관차 + 태리

private struct EngineCarView: View {
    let width: CGFloat
    let height: CGFloat
    let reduceMotion: Bool
    let paused: Bool

    private let taeri = Draw.person(Looks.taeri, .wave)

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion || paused ? 3600 : 1.0 / 24, paused: reduceMotion || paused)) { tl in
            let t = (reduceMotion || paused) ? 0.35 : tl.date.timeIntervalSinceReferenceDate
            // 위쪽 여유 포함 높이에 그려서 태리 머리·연기가 보이게
            Canvas { ctx, size in
                drawEngine(ctx, size, t: t)
            }
            .frame(width: width, height: height + 44)
        }
        .frame(width: width, height: height + 44, alignment: .bottom)
        .accessibilityElement()
        .accessibilityLabel("태리가 탄 기관차")
    }

    private func drawEngine(_ ctx: GraphicsContext, _ size: CGSize, t: Double) {
        // size 는 여유 높이 포함. 바퀴를 아래쪽에 맞춤
        let s = min(size.width / 160, size.height / 175)
        let c = ctx.moved(size.width * 0.48, size.height * 0.90, scale: s)

        // 연기
        if !reduceMotion {
            for i in 0..<4 {
                let phase = (t * 0.9 + Double(i) * 0.35).truncatingRemainder(dividingBy: 1.4)
                let y = -130 - CGFloat(phase) * 36
                let x = -22 + CGFloat(sin(t * 2 + Double(i))) * 6
                let r = 8 + CGFloat(phase) * 10
                c.paint(Sh.circle(x, y, r), Color.white.opacity(0.55 - phase * 0.3))
            }
        } else {
            c.paint(Sh.circle(-22, -138, 12), Color.white.opacity(0.5))
            c.paint(Sh.circle(-10, -152, 9), Color.white.opacity(0.35))
        }

        // 차체
        let body = Color(hex: "#3fb6c6")
        let cabin = Color(hex: "#2f9aa8")
        c.blob(Sh.rect(-55, -70, 100, 48, 12), body)
        c.blob(Sh.rect(-22, -112, 56, 46, 10), cabin)
        // 창문 (태리가 내다보는 자리)
        c.blob(Sh.rect(-14, -104, 40, 28, 6), Color(hex: "#d8eefa"), 1.6)
        // 굴뚝
        c.blob(Sh.rect(-36, -136, 16, 28, 4), Pal.dark)
        c.blob(Sh.rect(-40, -140, 24, 8, 3), Pal.red)
        // 코
        c.blob(Sh.circle(48, -48, 16), body)
        c.blob(Sh.circle(58, -48, 6), Pal.yellow, 1.5)
        // 지붕
        c.blob(Sh.rect(-26, -120, 64, 12, 5), Pal.red)

        // 바퀴
        drawWheel(c, at: pt(-28, -14), t: t)
        drawWheel(c, at: pt(18, -14), t: t)
        drawWheel(c, at: pt(48, -14), t: t, small: true)

        // 연결기
        c.blob(Sh.rect(52, -40, 14, 10, 3), Pal.dark, 1.5)

        // 태리 (앞칸 창) — wave 포즈가 시간에 따라 손·볼을 살림
        taeri.art(c.moved(4, -58, scale: 1.35), paused ? 0.4 : t)
    }

    private func drawWheel(_ c: GraphicsContext, at p: CGPoint, t: Double, small: Bool = false) {
        let r: CGFloat = small ? 11 : 15
        let hub = c.moved(p.x, p.y)
        hub.blob(Sh.circle(0, 0, r), Pal.dark)
        hub.paint(Sh.circle(0, 0, r * 0.45), Pal.grey)
        let spin = reduceMotion || paused ? 0.2 : t * 5
        for i in 0..<4 {
            let a = spin + Double(i) * .pi / 2
            let x = CGFloat(cos(a)) * r * 0.7
            let y = CGFloat(sin(a)) * r * 0.7
            hub.ink(Sh.seg(0, 0, x, y), 2.2, Pal.grey)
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
        Button(action: action) {
            TimelineView(.animation(minimumInterval: reduceMotion ? 3600 : 1.0 / 24, paused: reduceMotion || dimmed || isLaunching)) { tl in
                let t = reduceMotion ? 0.0 : tl.date.timeIntervalSinceReferenceDate
                ZStack(alignment: .bottom) {
                    CarChassis(
                        color: kind.color,
                        shade: kind.shade,
                        width: width,
                        height: height,
                        t: t,
                        spinning: !reduceMotion && !dimmed && !isLaunching,
                        highlighted: isLaunching
                    )

                    VStack(spacing: 10) {
                        ZStack {
                            Circle().fill(Color.white.opacity(0.95))
                            if let name = kind.tileImage {
                                Image(name)
                                    .resizable()
                                    .interpolation(.high)
                                    .scaledToFit()
                                    .padding(16)
                                    .accessibilityHidden(true)
                            } else {
                                Image(systemName: kind.symbol)
                                    .font(.system(size: 52, weight: .bold))
                                    .foregroundColor(kind.color)
                            }
                        }
                        .frame(width: 100, height: 100)

                        Text(kind.title)
                            .font(.system(size: 28, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)
                            .minimumScaleFactor(0.8)
                            .lineLimit(1)
                        Text(kind.subtitle)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundColor(.white.opacity(0.92))
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.horizontal, 12)
                    }
                    .padding(.bottom, 36)
                    .padding(.top, 12)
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
            let bob: CGFloat = spinning ? CGFloat(sin(t * 10)) * 1.2 : 0
            let c = ctx.moved(0, bob)

            // 그림자 받침
            c.paint(Sh.rect(10, size.height - 18, size.width - 20, 10, 5), shade.opacity(0.55))

            // 차체
            let body = CGRect(x: 8, y: 8, width: size.width - 16, height: size.height - 40)
            c.fill(Path(roundedRect: body, cornerRadius: 28, style: .continuous), with: .color(color))
            c.stroke(
                Path(roundedRect: body, cornerRadius: 28, style: .continuous),
                with: .color(Color.seekInk.opacity(0.35)),
                style: StrokeStyle(lineWidth: 3, lineJoin: .round)
            )

            // 지붕 스트립
            c.fill(
                Path(roundedRect: CGRect(x: 18, y: 14, width: size.width - 36, height: 16), cornerRadius: 8, style: .continuous),
                with: .color(shade.opacity(0.55))
            )

            // 연결기
            c.blob(Sh.rect(-2, size.height * 0.55, 12, 14, 3), Pal.dark, 1.4)
            c.blob(Sh.rect(size.width - 10, size.height * 0.55, 12, 14, 3), Pal.dark, 1.4)

            // 바퀴
            drawWheel(ctx, at: pt(36, size.height - 22), t: t, spinning: spinning)
            drawWheel(ctx, at: pt(size.width - 36, size.height - 22), t: t, spinning: spinning)

            if highlighted {
                c.stroke(
                    Path(roundedRect: body.insetBy(dx: -3, dy: -3), cornerRadius: 30, style: .continuous),
                    with: .color(Color.white.opacity(0.85)),
                    style: StrokeStyle(lineWidth: 4)
                )
            }
        }
        .frame(width: width, height: height)
    }

    private func drawWheel(_ ctx: GraphicsContext, at p: CGPoint, t: Double, spinning: Bool) {
        let hub = ctx.moved(p.x, p.y)
        hub.blob(Sh.circle(0, 0, 14), Pal.dark)
        hub.paint(Sh.circle(0, 0, 6), Pal.grey)
        let spin = spinning ? t * 5 : 0.15
        for i in 0..<4 {
            let a = spin + Double(i) * .pi / 2
            hub.ink(
                Sh.seg(0, 0, CGFloat(cos(a)) * 9, CGFloat(sin(a)) * 9),
                2,
                Pal.grey
            )
        }
    }
}

private struct TrainCarButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .offset(y: configuration.isPressed ? 4 : 0)
            .animation(.spring(response: 0.25, dampingFraction: 0.62), value: configuration.isPressed)
    }
}
