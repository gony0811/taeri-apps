import SwiftUI

@main
struct TaeriAppsApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
        }
    }
}

/// 놀이터에 들어 있는 놀이들. 새 놀이를 만들면 여기에 한 줄 추가하고 RootView에 화면을 연결해요.
enum PlayKind: String, CaseIterable, Identifiable {
    case coloring
    case seek
    case drawing

    var id: String { rawValue }

    var title: String {
        switch self {
        case .coloring: return "색칠공부"
        case .seek: return "숨은그림 찾기"
        case .drawing: return "그림 그리기"
        }
    }

    var subtitle: String {
        switch self {
        case .coloring: return "색연필로 쓱쓱 칠해요"
        case .seek: return "큰 그림 속에서 친구들을 찾아요"
        case .drawing: return "빈 도화지에 맘껏 그려요"
        }
    }

    var symbol: String {
        switch self {
        case .coloring: return "paintpalette.fill"
        case .seek: return "magnifyingglass"
        case .drawing: return "paintbrush.pointed.fill" // 에셋 없을 때 대비
        }
    }

    /// 커스텀 타일 아이콘 에셋 이름. 있으면 SF Symbol 대신 써요.
    var tileImage: String? {
        switch self {
        case .drawing: return "PlayDrawing"
        default: return nil
        }
    }

    var color: Color {
        switch self {
        case .coloring: return Color(hex: "#e8453c")
        case .seek: return Color(hex: "#3f8fd2")
        case .drawing: return Color(hex: "#e8a317")
        }
    }

    var shade: Color {
        switch self {
        case .coloring: return Color(hex: "#b5302a")
        case .seek: return Color(hex: "#2b6ea8")
        case .drawing: return Color(hex: "#c4840f")
        }
    }
}

struct RootView: View {
    // 실행 인자 `-startPlay seek` 로 바로 놀이를 열 수 있어요 (시험용)
    @State private var current: PlayKind? = UserDefaults.standard.string(forKey: "startPlay").flatMap(PlayKind.init(rawValue:))

    var body: some View {
        ZStack {
            switch current {
            case .none:
                HomeView { kind in
                    withAnimation(.easeInOut(duration: 0.25)) { current = kind }
                }
                .transition(.opacity)
            case .coloring:
                ColoringView()
                    .transition(.opacity)
            case .seek:
                SeekView()
                    .transition(.opacity)
            case .drawing:
                DrawingView()
                    .transition(.opacity)
            }
        }
        .environment(\.goHome, {
            withAnimation(.easeInOut(duration: 0.25)) { current = nil }
        })
        .preferredColorScheme(.light)
    }
}

// MARK: - 처음 화면으로 돌아가기

private struct GoHomeKey: EnvironmentKey {
    static let defaultValue: () -> Void = {}
}

extension EnvironmentValues {
    var goHome: () -> Void {
        get { self[GoHomeKey.self] }
        set { self[GoHomeKey.self] = newValue }
    }
}

struct HomeButton: View {
    @Environment(\.goHome) private var goHome

    var body: some View {
        Button {
            goHome()
        } label: {
            Image(systemName: "house.fill")
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.white)
                .frame(width: 50, height: 50)
                .background(Circle().fill(Color(hex: "#6aa84f")))
                .background(Circle().fill(Color(hex: "#4e8a38")).offset(y: 3))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("처음 화면")
    }
}

// MARK: - 처음 화면

struct HomeView: View {
    let open: (PlayKind) -> Void

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height
            ZStack {
                Color.deskBG.ignoresSafeArea()
                HomeDecor().ignoresSafeArea().allowsHitTesting(false)
                VStack(spacing: wide ? 28 : 40) {
                    (Text("태리").foregroundColor(.crayon) + Text("의 놀이터").foregroundColor(.ink))
                        .font(.system(size: 64, weight: .heavy, design: .rounded))
                    Text("무엇을 하고 놀까?")
                        .font(.system(size: 26, weight: .bold, design: .rounded))
                        .foregroundColor(.soft)
                    let tiles = ForEach(PlayKind.allCases) { kind in
                        PlayTile(kind: kind) { open(kind) }
                    }
                    if wide {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 28) { tiles }
                                .padding(.horizontal, 8)
                        }
                    } else {
                        ScrollView(showsIndicators: false) {
                            VStack(spacing: 24) { tiles }
                        }
                    }
                }
                .padding(32)
            }
        }
    }
}

struct PlayTile: View {
    let kind: PlayKind
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 16) {
                ZStack {
                    Circle().fill(Color.white.opacity(0.95))
                    if let name = kind.tileImage {
                        Image(name)
                            .resizable()
                            .interpolation(.high)
                            .scaledToFit()
                            .padding(18)
                            .accessibilityHidden(true)
                    } else {
                        Image(systemName: kind.symbol)
                            .font(.system(size: 64, weight: .bold))
                            .foregroundColor(kind.color)
                    }
                }
                .frame(width: 130, height: 130)
                Text(kind.title)
                    .font(.system(size: 34, weight: .heavy, design: .rounded))
                    .foregroundColor(.white)
                Text(kind.subtitle)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                    .foregroundColor(.white.opacity(0.9))
            }
            .frame(width: 340, height: 320)
            .background(RoundedRectangle(cornerRadius: 36, style: .continuous).fill(kind.color))
            .background(RoundedRectangle(cornerRadius: 36, style: .continuous).fill(kind.shade).offset(y: 8))
        }
        .buttonStyle(TileStyle())
        .accessibilityLabel(kind.title)
    }
}

struct TileStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.25, dampingFraction: 0.6), value: configuration.isPressed)
    }
}

/// 처음 화면 바탕에 흩어진 작은 별·동그라미
struct HomeDecor: View {
    var body: some View {
        Canvas { ctx, size in
            var r = SeededRNG(seed: 7)
            let colors = GameStore.pencils.map { Color(hex: $0.hex) }
            for i in 0..<36 {
                let x = r.r(0, size.width)
                let y = r.r(0, size.height)
                let s = r.r(8, 22)
                let c = colors[i % colors.count].opacity(0.35)
                if i % 3 == 0 {
                    ctx.fill(Sh.star(x, y, s, s * 0.45), with: .color(c))
                } else {
                    ctx.fill(Sh.circle(x, y, s * 0.5), with: .color(c))
                }
            }
        }
    }
}
