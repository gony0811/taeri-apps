import SwiftUI

private func rounded(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

/// 색칠공부 (원래 TaeriColoring 앱의 ContentView)
struct ColoringView: View {
    @StateObject private var store = GameStore()
    @State private var confirmReset = false

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width >= 700
            ZStack {
                Color.deskBG.ignoresSafeArea()
                VStack(spacing: 0) {
                    HeaderView(store: store)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 8)
                    if wide {
                        HStack(spacing: 0) {
                            boardArea
                            SidePanel(store: store, confirmReset: $confirmReset)
                                .frame(width: 300)
                        }
                    } else {
                        boardArea
                        BottomTray(store: store, confirmReset: $confirmReset)
                    }
                }
                if store.showCheer {
                    CheerView(store: store)
                        .transition(.opacity)
                }
            }
            .animation(.easeOut(duration: 0.25), value: store.showCheer)
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $store.showPicker) {
            PickerView(store: store)
        }
        .alert("새 종이로 바꿀까요?", isPresented: $confirmReset) {
            Button("아니요", role: .cancel) {}
            Button("네, 새로 할래요", role: .destructive) { store.reset() }
        } message: {
            Text("지금 칠한 색이 모두 지워져요.")
        }
    }

    private var boardArea: some View {
        GeometryReader { g in
            let side = max(0, min(g.size.width, g.size.height) - 24)
            BoardView(store: store, side: side)
                .position(x: g.size.width / 2, y: g.size.height / 2)
        }
        .overlay(alignment: .topTrailing) {
            Text("\(store.filledCount) / \(store.requiredCount)")
                .font(rounded(16))
                .foregroundColor(.soft)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(Capsule().fill(Color.card))
                .shadow(color: .black.opacity(0.12), radius: 3, y: 1)
                .padding(10)
        }
    }
}

// MARK: - 위쪽 제목줄

struct HeaderView: View {
    @ObservedObject var store: GameStore

    var body: some View {
        HStack(spacing: 10) {
            HomeButton()
            (Text("태리").foregroundColor(.crayon) + Text("의 색칠공부").foregroundColor(.ink))
                .font(rounded(30, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Spacer(minLength: 4)
            Text(store.picture.name)
                .font(rounded(20))
                .foregroundColor(.soft)
                .lineLimit(1)
            Spacer(minLength: 4)
            Button {
                store.showPicker = true
            } label: {
                Label("그림 고르기", systemImage: "square.grid.2x2.fill")
                    .font(rounded(18))
                    .foregroundColor(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color.crayon))
                    .background(Capsule().fill(Color.crayonDark).offset(y: 3))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - 도화지

struct BoardView: View {
    @ObservedObject var store: GameStore
    let side: CGFloat
    @State private var dragging = false

    var body: some View {
        PaperView(picture: store.picture, state: store.state, live: store.liveStroke)
            .frame(width: side, height: side)
            .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            .background(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white)
                    .shadow(color: Color(hex: "#50321a").opacity(0.25), radius: 10, y: 6)
            )
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { v in
                        guard side > 0 else { return }
                        let p = CGPoint(x: v.location.x * 400 / side, y: v.location.y * 400 / side)
                        store.dragChanged(p, first: !dragging)
                        dragging = true
                    }
                    .onEnded { _ in
                        dragging = false
                        store.dragEnded()
                    }
            )
    }
}

// MARK: - 도구

struct ToolButton: View {
    let icon: String
    let label: String
    var on = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 24, weight: .semibold))
                Text(label).font(rounded(14))
            }
            .frame(minWidth: 62, minHeight: 56)
            .foregroundColor(on ? .ink : .soft)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(on ? Color.card : Color.clear)
                    .shadow(color: .black.opacity(on ? 0.12 : 0), radius: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
    }
}

struct ToolButtons: View {
    @ObservedObject var store: GameStore
    @Binding var confirmReset: Bool

    var body: some View {
        ToolButton(icon: "paintbrush.fill", label: "칠하기", on: store.tool == .fill) { store.tool = .fill }
        ToolButton(icon: "pencil.tip", label: "그리기", on: store.tool == .draw) { store.tool = .draw }
        ToolButton(icon: "eraser.fill", label: "지우개", on: store.tool == .erase) { store.tool = .erase }
        ToolButton(icon: "arrow.uturn.backward", label: "되돌리기") { store.undo() }
        ToolButton(icon: "doc", label: "새 종이") { confirmReset = true }
    }
}

struct SizeRow: View {
    @ObservedObject var store: GameStore

    var body: some View {
        HStack(spacing: 8) {
            ForEach(GameStore.sizes, id: \.self) { s in
                Button {
                    store.size = s
                } label: {
                    Circle()
                        .fill(Color(hex: store.color))
                        .overlay(Circle().stroke(Color.black.opacity(0.15)))
                        .frame(width: 6 + s * 0.65, height: 6 + s * 0.65)
                        .frame(width: 48, height: 48)
                        .background(Circle().fill(store.size == s ? Color.card : Color.clear))
                }
                .buttonStyle(.plain)
                .accessibilityLabel(s < 10 ? "가는 선" : s < 20 ? "보통 선" : "굵은 선")
            }
        }
    }
}

// MARK: - 색연필

struct PencilView: View {
    let color: Color
    let selected: Bool

    private static let wood = SVGPath.parse("M8 40 L20 4 L32 40Z")
    private static let tip = SVGPath.parse("M15.3 18 L20 4 L24.7 18 Q20 20 15.3 18Z")
    private static let shaft = SVGPath.parse("M8 40 Q11 36 14 40 Q17 36 20 40 Q23 36 26 40 Q29 36 32 40 V120 H8Z")

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 40, y: size.height / 120)
            ctx.fill(Self.wood, with: .color(Color(hex: "#f2cf9b")))
            ctx.stroke(Self.wood, with: .color(.black.opacity(0.15)), lineWidth: 1)
            ctx.fill(Self.tip, with: .color(color))
            ctx.stroke(Self.tip, with: .color(.black.opacity(0.2)), lineWidth: 1)
            ctx.fill(Self.shaft, with: .color(color))
            ctx.stroke(Self.shaft, with: .color(.black.opacity(0.18)), lineWidth: 1)
            ctx.fill(Path(CGRect(x: 11.5, y: 44, width: 4, height: 76)), with: .color(.white.opacity(0.35)))
            ctx.fill(Path(CGRect(x: 25, y: 44, width: 4, height: 76)), with: .color(.black.opacity(0.1)))
        }
        .frame(width: 42, height: 104)
        .shadow(color: .black.opacity(0.25), radius: 1, y: 2)
        .offset(y: selected ? 0 : 22)
        .animation(.spring(response: 0.3, dampingFraction: 0.55), value: selected)
    }
}

struct PencilButton: View {
    @ObservedObject var store: GameStore
    let name: String
    let hex: String

    var body: some View {
        Button {
            store.pick(color: hex)
        } label: {
            PencilView(color: Color(hex: hex), selected: store.color == hex)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
    }
}

// MARK: - 세로 화면: 아래 / 가로 화면: 오른쪽

struct BottomTray: View {
    @ObservedObject var store: GameStore
    @Binding var confirmReset: Bool

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 6) {
                ToolButtons(store: store, confirmReset: $confirmReset)
            }
            if store.tool == .draw {
                SizeRow(store: store)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(GameStore.pencils, id: \.hex) { p in
                        PencilButton(store: store, name: p.name, hex: p.hex)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 16)
            }
            .frame(height: 104)
            .clipped()
        }
        .padding(.top, 8)
        .frame(maxWidth: .infinity)
        .background(
            Color.desk
                .overlay(alignment: .top) { Color.deskEdge.frame(height: 3) }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

struct SidePanel: View {
    @ObservedObject var store: GameStore
    @Binding var confirmReset: Bool

    var body: some View {
        ScrollView {
            VStack(spacing: 10) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 4), spacing: 6) {
                    ToolButtons(store: store, confirmReset: $confirmReset)
                }
                if store.tool == .draw {
                    SizeRow(store: store)
                }
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(46), spacing: 2), count: 5), spacing: 0) {
                    ForEach(GameStore.pencils, id: \.hex) { p in
                        PencilButton(store: store, name: p.name, hex: p.hex)
                    }
                }
                .padding(.top, 10)
                .padding(.bottom, 30)
            }
            .padding(12)
        }
        .background(
            Color.desk
                .overlay(alignment: .leading) { Color.deskEdge.frame(width: 3) }
                .ignoresSafeArea()
        )
    }
}

// MARK: - 그림 고르기

struct PickerView: View {
    @ObservedObject var store: GameStore

    private var groups: [String] {
        var seen: [String] = []
        for p in PICTURES where !seen.contains(p.group) { seen.append(p.group) }
        return seen
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("어떤 그림을 칠해 볼까?")
                    .font(rounded(30, .heavy))
                    .foregroundColor(.ink)
                ForEach(groups, id: \.self) { group in
                    Text(group)
                        .font(rounded(22))
                        .foregroundColor(.soft)
                        .padding(.top, 8)
                    LazyVGrid(columns: [GridItem(.adaptive(minimum: 150), spacing: 14)], spacing: 14) {
                        ForEach(PICTURES.filter { $0.group == group }) { p in
                            thumb(p)
                        }
                    }
                }
            }
            .padding(24)
        }
        .background(Color.card.ignoresSafeArea())
    }

    private func thumb(_ p: Picture) -> some View {
        let st = store.states[p.id] ?? PicState()
        return Button {
            store.select(p.id)
        } label: {
            VStack(spacing: 6) {
                PaperView(picture: p, state: st, grain: false)
                    .aspectRatio(1, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                Text(p.name + (st.done ? " ★" : ""))
                    .font(rounded(17))
                    .foregroundColor(.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(Color.white))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(p.id == store.currentID ? Color.crayon : Color.clear, lineWidth: 4)
            )
            .shadow(color: .black.opacity(0.1), radius: 0, y: 3)
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 다 칠했을 때

struct PillButton: ButtonStyle {
    var main = false
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(rounded(20))
            .foregroundColor(main ? .white : .ink)
            .padding(.horizontal, 22)
            .padding(.vertical, 12)
            .background(Capsule().fill(main ? Color.crayon : Color(hex: "#efe0c8")))
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
    }
}

struct CheerView: View {
    @ObservedObject var store: GameStore
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            Color.black.opacity(0.45).ignoresSafeArea()
            VStack(spacing: 14) {
                Text("와! 다 칠했어요!")
                    .font(rounded(46, .heavy))
                    .foregroundColor(.crayon)
                    .multilineTextAlignment(.center)
                Text("태리 최고! \(store.picture.name) 그림이 정말 멋져요.")
                    .font(rounded(18))
                    .foregroundColor(.ink)
                    .multilineTextAlignment(.center)
                PaperView(picture: store.picture, state: store.state, grain: false)
                    .frame(width: 220, height: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
                HStack(spacing: 12) {
                    Button("더 꾸미기") { store.showCheer = false }
                        .buttonStyle(PillButton())
                    Button("다른 그림 칠하기") {
                        store.showCheer = false
                        store.showPicker = true
                    }
                    .buttonStyle(PillButton(main: true))
                }
            }
            .padding(28)
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Color.card))
            .frame(maxWidth: 460)
            .padding(24)
            if !reduceMotion {
                ConfettiView()
                    .ignoresSafeArea()
                    .allowsHitTesting(false)
            }
        }
    }
}

struct ConfettiView: View {
    struct Piece {
        let x: CGFloat
        let speed: CGFloat
        let spin: Double
        let delay: Double
        let color: Color
    }

    @State private var start = Date()
    @State private var pieces: [Piece] = (0..<70).map { i in
        Piece(x: .random(in: 0...1),
              speed: .random(in: 0.28...0.55),
              spin: .random(in: 120...420),
              delay: .random(in: 0...0.6),
              color: Color(hex: GameStore.pencils[i % 10].hex))
    }

    var body: some View {
        TimelineView(.animation) { tl in
            Canvas { ctx, size in
                let t = tl.date.timeIntervalSince(start)
                for p in pieces {
                    let tt = t - p.delay
                    guard tt > 0 else { continue }
                    let y = -20 + CGFloat(tt) * p.speed * size.height
                    guard y < size.height + 20 else { continue }
                    var c = ctx
                    c.translateBy(x: p.x * size.width, y: y)
                    c.rotate(by: .degrees(tt * p.spin))
                    c.fill(Path(roundedRect: CGRect(x: -6, y: -9, width: 12, height: 18), cornerRadius: 3),
                           with: .color(p.color))
                }
            }
        }
    }
}
