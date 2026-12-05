import SwiftUI

// 색칠할 그림들. 모든 그림은 400x400 좌표계.
// regions: 눌러서 칠하는 칸 (뒤 → 앞 순서). 앞쪽 bg개는 배경이라 "다 칠했어요" 판정에서 빠짐.
// deco: 칠할 수 없는 눈·입 같은 장식.

enum DecoStyle { case line, dark, white }

struct Deco {
    let path: Path
    let style: DecoStyle
}

struct Picture: Identifiable {
    let id: String
    let name: String
    let group: String
    let bg: Int
    let regions: [Path]
    let deco: [Deco]
}

// MARK: - 그림 도우미 (그림 목록은 PictureData.swift, 자동 생성)

func C(_ cx: CGFloat, _ cy: CGFloat, _ r: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: cx - r, y: cy - r, width: r * 2, height: r * 2))
}

func E(_ cx: CGFloat, _ cy: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
    Path(ellipseIn: CGRect(x: cx - rx, y: cy - ry, width: rx * 2, height: ry * 2))
}

func P(_ d: String) -> Path { SVGPath.parse(d) }

/// 아래가 둥근 다리
func leg(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat) -> Path {
    let r = w / 2
    let k: CGFloat = 0.5523
    let yb = y + h - r
    let cx = x + r
    var p = Path()
    p.move(to: CGPoint(x: x, y: y))
    p.addLine(to: CGPoint(x: x + w, y: y))
    p.addLine(to: CGPoint(x: x + w, y: yb))
    p.addCurve(to: CGPoint(x: cx, y: yb + r),
               control1: CGPoint(x: x + w, y: yb + k * r),
               control2: CGPoint(x: cx + k * r, y: yb + r))
    p.addCurve(to: CGPoint(x: x, y: yb),
               control1: CGPoint(x: cx - k * r, y: yb + r),
               control2: CGPoint(x: x, y: yb + k * r))
    p.closeSubpath()
    return p
}

func line(_ d: String) -> Deco { Deco(path: P(d), style: .line) }
func dark(_ p: Path) -> Deco { Deco(path: p, style: .dark) }
func eye(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat = 9) -> [Deco] {
    [Deco(path: C(x, y, r), style: .dark),
     Deco(path: C(x + r * 0.35, y - r * 0.35, r * 0.32), style: .white)]
}

func join(_ parts: [Deco]...) -> [Deco] { parts.flatMap { $0 } }

// MARK: - SVG 경로 읽기 (M L H V Q T Z, 대·소문자)

enum SVGPath {
    static func parse(_ d: String) -> Path {
        var tokens: [String] = []
        var cur = ""
        for ch in d {
            if ch.isLetter {
                if !cur.isEmpty { tokens.append(cur); cur = "" }
                tokens.append(String(ch))
            } else if ch == "-" {
                if !cur.isEmpty { tokens.append(cur) }
                cur = "-"
            } else if ch == " " || ch == "," || ch == "\n" {
                if !cur.isEmpty { tokens.append(cur); cur = "" }
            } else {
                cur.append(ch)
            }
        }
        if !cur.isEmpty { tokens.append(cur) }

        var path = Path()
        var i = 0
        var cmd = "M"
        var p = CGPoint.zero
        var start = CGPoint.zero
        var lastCtrl: CGPoint? = nil

        func num() -> CGFloat {
            guard i < tokens.count else { return 0 }
            let v = Double(tokens[i]) ?? 0
            i += 1
            return CGFloat(v)
        }

        while i < tokens.count {
            if let f = tokens[i].first, f.isLetter {
                cmd = tokens[i]
                i += 1
                if cmd == "Z" || cmd == "z" {
                    path.closeSubpath()
                    p = start
                    lastCtrl = nil
                    continue
                }
            } else if cmd == "Z" || cmd == "z" {
                i += 1
                continue
            }
            let rel = cmd == cmd.lowercased()
            let ox: CGFloat = rel ? p.x : 0
            let oy: CGFloat = rel ? p.y : 0
            switch cmd.uppercased() {
            case "M":
                let x = ox + num(); let y = oy + num()
                p = CGPoint(x: x, y: y)
                path.move(to: p)
                start = p
                lastCtrl = nil
                cmd = rel ? "l" : "L"
            case "L":
                let x = ox + num(); let y = oy + num()
                p = CGPoint(x: x, y: y)
                path.addLine(to: p)
                lastCtrl = nil
            case "H":
                p = CGPoint(x: ox + num(), y: p.y)
                path.addLine(to: p)
                lastCtrl = nil
            case "V":
                p = CGPoint(x: p.x, y: oy + num())
                path.addLine(to: p)
                lastCtrl = nil
            case "Q":
                let cx = ox + num(); let cy = oy + num()
                let ex = ox + num(); let ey = oy + num()
                let c = CGPoint(x: cx, y: cy)
                p = CGPoint(x: ex, y: ey)
                path.addQuadCurve(to: p, control: c)
                lastCtrl = c
            case "T":
                let c = lastCtrl.map { CGPoint(x: 2 * p.x - $0.x, y: 2 * p.y - $0.y) } ?? p
                let ex = ox + num(); let ey = oy + num()
                p = CGPoint(x: ex, y: ey)
                path.addQuadCurve(to: p, control: c)
                lastCtrl = c
            default:
                i += 1
            }
        }
        return path
    }
}
