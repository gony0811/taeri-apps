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
    @State private var current: PlayKind? = ProcessInfo.processInfo.environment["startPlay"].flatMap(PlayKind.init(rawValue:))
        ?? UserDefaults.standard.string(forKey: "startPlay").flatMap(PlayKind.init(rawValue:))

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

    /// 시뮬레이터에서 가로 레이아웃을 찍을 때: `-forceWideHome`
    private var forceWideDemo: Bool {
        ProcessInfo.processInfo.arguments.contains("-forceWideHome")
    }

    var body: some View {
        // 시안 A: 가로 패럴랙스 열차 런처 (`TrainHome.swift`)
        if forceWideDemo {
            GeometryReader { geo in
                let scale = min(geo.size.width / 1180, geo.size.height / 820)
                ZStack {
                    Color(hex: "#2b211c").ignoresSafeArea()
                    TrainHomeView(open: open, forceWide: true)
                        .frame(width: 1180, height: 820)
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .scaleEffect(scale)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        } else {
            TrainHomeView(open: open)
        }
    }
}
