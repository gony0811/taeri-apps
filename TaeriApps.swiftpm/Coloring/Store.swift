import SwiftUI
import AudioToolbox

enum Tool { case fill, draw, erase }

func dist(_ a: CGPoint, _ b: CGPoint) -> CGFloat {
    let dx = a.x - b.x, dy = a.y - b.y
    return (dx * dx + dy * dy).squareRoot()
}

struct Stroke: Codable, Equatable {
    var points: [CGPoint]
    var color: String
    var width: CGFloat

    /// 점들을 부드러운 곡선으로 잇는다
    var path: Path {
        var p = Path()
        guard let first = points.first else { return p }
        p.move(to: first)
        if points.count == 1 {
            p.addLine(to: CGPoint(x: first.x, y: first.y + 0.1))
            return p
        }
        if points.count > 2 {
            for i in 1..<(points.count - 1) {
                let a = points[i], b = points[i + 1]
                p.addQuadCurve(to: CGPoint(x: (a.x + b.x) / 2, y: (a.y + b.y) / 2), control: a)
            }
        }
        p.addLine(to: points[points.count - 1])
        return p
    }
}

struct Pencil: Hashable {
    let name: String
    let hex: String
}

struct PicState: Codable {
    var fills: [Int: String] = [:]
    var strokes: [Stroke] = []
    var done = false
}

private enum Action {
    case fill(Int, String?)
    case stroke
    case unstroke(Stroke, Int)
}

final class GameStore: ObservableObject {
    static let pencils: [Pencil] = [
        Pencil(name: "빨강", hex: "#e53935"), Pencil(name: "주황", hex: "#fb8c00"), Pencil(name: "노랑", hex: "#fdd835"), Pencil(name: "연두", hex: "#9ccc65"),
        Pencil(name: "초록", hex: "#2e9d4a"), Pencil(name: "하늘", hex: "#4fc3f7"), Pencil(name: "파랑", hex: "#1e78d8"), Pencil(name: "남색", hex: "#3949ab"),
        Pencil(name: "보라", hex: "#8e24aa"), Pencil(name: "분홍", hex: "#f06292"), Pencil(name: "살구", hex: "#ffcc99"), Pencil(name: "갈색", hex: "#a1673f"),
        Pencil(name: "고동", hex: "#5d4037"), Pencil(name: "회색", hex: "#9e9e9e"), Pencil(name: "검정", hex: "#333333"), Pencil(name: "하양", hex: "#ffffff"),
    ]
    static let sizes: [CGFloat] = [6, 14, 28]

    @Published var states: [String: PicState] = [:]
    @Published var currentID: String
    @Published var tool: Tool = .fill
    @Published var color: String = "#e53935"
    @Published var size: CGFloat = 14
    @Published var liveStroke: Stroke? = nil
    @Published var showPicker = false
    @Published var showCheer = false

    private var history: [Action] = []
    private let statesKey = "taeri-states"
    private let lastKey = "taeri-last"

    init() {
        let d = UserDefaults.standard
        var loaded: [String: PicState] = [:]
        if let data = d.data(forKey: "taeri-states"),
           let s = try? JSONDecoder().decode([String: PicState].self, from: data) {
            loaded = s
        }
        let last = d.string(forKey: "taeri-last")
        let known = PICTURES.contains { $0.id == last }
        currentID = known ? (last ?? PICTURES[0].id) : PICTURES[0].id
        states = loaded
        showPicker = !known
    }

    var picture: Picture { PICTURES.first { $0.id == currentID } ?? PICTURES[0] }

    var state: PicState {
        get { states[currentID] ?? PicState() }
        set { states[currentID] = newValue }
    }

    var requiredCount: Int { picture.regions.count - picture.bg }
    var filledCount: Int {
        let s = state
        return (picture.bg..<picture.regions.count).filter { s.fills[$0] != nil }.count
    }

    // MARK: 그림 / 도구

    func select(_ id: String) {
        currentID = id
        history = []
        liveStroke = nil
        showPicker = false
        UserDefaults.standard.set(id, forKey: lastKey)
    }

    func pick(color hex: String) {
        color = hex
        if tool == .erase { tool = .fill }
        click()
    }

    func reset() {
        states[currentID] = PicState()
        history = []
        save()
    }

    // MARK: 손가락 움직임

    func dragChanged(_ p: CGPoint, first: Bool) {
        switch tool {
        case .fill:
            guard first, let i = regionIndex(at: p) else { return }
            setFill(i, color)
            click()
            save()
            checkDone()
        case .draw:
            if first || liveStroke == nil {
                liveStroke = Stroke(points: [p], color: color, width: size)
            } else if let lastPoint = liveStroke?.points.last,
                      dist(p, lastPoint) >= 1.5 {
                liveStroke?.points.append(p)
            }
        case .erase:
            erase(at: p)
        }
    }

    func dragEnded() {
        if let s = liveStroke {
            state.strokes.append(s)
            history.append(.stroke)
            liveStroke = nil
            save()
        }
        if tool == .erase {
            save()
        }
    }

    func undo() {
        guard let h = history.popLast() else { return }
        switch h {
        case let .fill(i, prev):
            setFill(i, prev, record: false)
        case .stroke:
            if !state.strokes.isEmpty { state.strokes.removeLast() }
        case let .unstroke(s, idx):
            state.strokes.insert(s, at: min(idx, state.strokes.count))
        }
        save()
    }

    // MARK: 내부

    private func regionIndex(at p: CGPoint) -> Int? {
        let regions = picture.regions
        for i in regions.indices.reversed() where regions[i].contains(p) {
            return i
        }
        return nil
    }

    private func setFill(_ i: Int, _ c: String?, record: Bool = true) {
        let prev = state.fills[i]
        if prev == c { return }
        if record { history.append(.fill(i, prev)) }
        state.fills[i] = c
    }

    private func erase(at p: CGPoint) {
        let strokes = state.strokes
        for idx in strokes.indices.reversed() {
            let s = strokes[idx]
            let reach = s.width / 2 + 8
            if s.points.contains(where: { dist($0, p) <= reach }) {
                history.append(.unstroke(s, idx))
                state.strokes.remove(at: idx)
                return
            }
        }
        if let i = regionIndex(at: p), state.fills[i] != nil {
            setFill(i, nil)
        }
    }

    private func checkDone() {
        guard filledCount >= requiredCount, !state.done else { return }
        state.done = true
        save()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
            self.showCheer = true
            for n in 0..<4 {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(n) * 0.15) {
                    AudioServicesPlaySystemSound(1104)
                }
            }
        }
    }

    private func click() {
        AudioServicesPlaySystemSound(1104)
    }

    private func save() {
        if let data = try? JSONEncoder().encode(states) {
            UserDefaults.standard.set(data, forKey: statesKey)
        }
    }
}
