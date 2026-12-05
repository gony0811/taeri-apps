import SwiftUI
import UIKit

extension Color {
    init(hex: String) {
        var s = hex
        if s.hasPrefix("#") { s.removeFirst() }
        let v = UInt32(s, radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xff) / 255,
                  green: Double((v >> 8) & 0xff) / 255,
                  blue: Double(v & 0xff) / 255)
    }
    static let deskBG = Color(hex: "#f6e7cf")
    static let desk = Color(hex: "#ecd5b3")
    static let deskEdge = Color(hex: "#d9bd94")
    static let ink = Color(hex: "#3b2a20")
    static let soft = Color(hex: "#8a6a52")
    static let crayon = Color(hex: "#e8453c")
    static let crayonDark = Color(hex: "#b5302a")
    static let card = Color(hex: "#fffaf2")
    static let line = Color(hex: "#2b2b2b")
}

/// 색칠 종이 한 장: 칠한 칸 + 그린 선 + 색연필 결 + 윤곽선
struct PaperView: View {
    let picture: Picture
    let state: PicState
    var live: Stroke? = nil
    var grain = true

    var body: some View {
        ZStack {
            FillLayer(picture: picture, state: state, live: live)
            if grain {
                Image(uiImage: Grain.image)
                    .resizable()
                    .interpolation(.medium)
                    .allowsHitTesting(false)
            }
            OutlineLayer(picture: picture)
                .equatable()
                .allowsHitTesting(false)
        }
    }
}

struct FillLayer: View {
    let picture: Picture
    let state: PicState
    let live: Stroke?

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 400, y: size.height / 400)
            ctx.fill(Path(CGRect(x: 0, y: 0, width: 400, height: 400)), with: .color(.white))
            for (i, region) in picture.regions.enumerated() {
                ctx.fill(region, with: .color(Color(hex: state.fills[i] ?? "#ffffff")))
            }
            var strokes = state.strokes
            if let live { strokes.append(live) }
            for s in strokes {
                ctx.stroke(s.path,
                           with: .color(Color(hex: s.color).opacity(0.9)),
                           style: StrokeStyle(lineWidth: s.width, lineCap: .round, lineJoin: .round))
            }
        }
    }
}

/// 윤곽선은 그림이 바뀔 때만 다시 그린다. 앞에 놓인 칸에 가려지는 선은 숨긴다.
struct OutlineLayer: View, Equatable {
    let picture: Picture

    static func == (a: OutlineLayer, b: OutlineLayer) -> Bool { a.picture.id == b.picture.id }

    var body: some View {
        Canvas { ctx, size in
            ctx.scaleBy(x: size.width / 400, y: size.height / 400)
            let style = StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round)
            let regions = picture.regions
            if regions.count > 1 {
                for i in 1..<regions.count {
                    var c = ctx
                    for j in (i + 1)..<regions.count {
                        c.clip(to: regions[j], options: .inverse)
                    }
                    c.stroke(regions[i], with: .color(.line), style: style)
                }
            }
            for d in picture.deco {
                switch d.style {
                case .line: ctx.stroke(d.path, with: .color(.line), style: style)
                case .dark: ctx.fill(d.path, with: .color(.line))
                case .white: ctx.fill(d.path, with: .color(.white))
                }
            }
        }
    }
}

/// 색연필 결: 비스듬한 흰 잔줄을 한 번만 그려 둔 그림
enum Grain {
    static let image: UIImage = {
        let n: CGFloat = 1024
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = false
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: n, height: n), format: format)
        return renderer.image { r in
            let g = r.cgContext
            g.setLineCap(.round)
            let a = -32 * CGFloat.pi / 180
            let dx = cos(a), dy = sin(a)
            for _ in 0..<14000 {
                let x = CGFloat.random(in: 0..<n)
                let y = CGFloat.random(in: 0..<n)
                let l = CGFloat.random(in: 6..<32)
                g.setStrokeColor(UIColor(white: 1, alpha: CGFloat.random(in: 0.12..<0.57)).cgColor)
                g.setLineWidth(CGFloat.random(in: 0.8..<2.6))
                g.move(to: CGPoint(x: x, y: y))
                g.addLine(to: CGPoint(x: x + dx * l, y: y + dy * l))
                g.strokePath()
            }
        }
    }()
}
