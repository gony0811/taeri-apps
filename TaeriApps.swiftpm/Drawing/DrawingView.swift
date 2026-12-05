import SwiftUI
import UIKit

private func dFont(_ size: CGFloat, _ weight: Font.Weight = .bold) -> Font {
    .system(size: size, weight: weight, design: .rounded)
}

/// 그림 그리기 — 빈 도화지에 자유롭게 그려요
struct DrawingView: View {
    @StateObject private var store = DrawingStore()

    var body: some View {
        GeometryReader { geo in
            let wide = geo.size.width > geo.size.height && geo.size.width >= 700
            ZStack {
                Color.deskBG.ignoresSafeArea()
                VStack(spacing: 0) {
                    DrawingHeader(store: store)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 8)
                    if wide {
                        HStack(spacing: 0) {
                            DrawingBoard(store: store)
                            DrawingSidePanel(store: store)
                                .frame(width: 320)
                        }
                    } else {
                        DrawingBoard(store: store)
                        DrawingBottomTray(store: store)
                    }
                }
                DrawingZoomControls(store: store)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: wide ? .bottomLeading : .bottomTrailing)
                    .padding(.leading, wide ? 18 : 0)
                    .padding(.trailing, wide ? 340 : 18)
                    .padding(.bottom, wide ? 18 : 210)
                    .allowsHitTesting(true)
            }
        }
        .preferredColorScheme(.light)
        .sheet(isPresented: $store.showLayers) {
            DrawingLayersSheet(store: store)
        }
        .sheet(isPresented: $store.showColorPicker) {
            DrawingFreeColorSheet(store: store)
        }
        .sheet(isPresented: $store.showPaperColors) {
            DrawingPaperSheet(store: store)
        }
        .sheet(item: Binding(
            get: { store.shareImage.map(SharePayload.init) },
            set: { if $0 == nil { store.shareImage = nil } }
        )) { payload in
            DrawingShareSheet(image: payload.image, store: store)
        }
        .alert("도화지를 모두 지울까요?", isPresented: $store.confirmClear) {
            Button("아니요", role: .cancel) {}
            Button("네, 지울래요", role: .destructive) { store.clearAll() }
        } message: {
            Text("그린 그림이 모두 사라져요. 도화지 색은 그대로예요.")
        }
    }
}

private struct SharePayload: Identifiable {
    let id = UUID()
    let image: UIImage
}

// MARK: - 위쪽 줄

struct DrawingHeader: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        HStack(spacing: 10) {
            HomeButton()
            (Text("태리").foregroundColor(Color(hex: "#e8a317")) + Text("의 그림 그리기").foregroundColor(.ink))
                .font(dFont(28, .heavy))
                .lineLimit(1)
                .minimumScaleFactor(0.55)
            Spacer(minLength: 4)
            Button {
                store.undo()
            } label: {
                Image(systemName: "arrow.uturn.backward")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(store.canUndo ? .ink : .soft.opacity(0.4))
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Color.card))
            }
            .buttonStyle(.plain)
            .disabled(!store.canUndo)
            .accessibilityLabel("되돌리기")

            Button {
                store.redo()
            } label: {
                Image(systemName: "arrow.uturn.forward")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(store.canRedo ? .ink : .soft.opacity(0.4))
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(Color.card))
            }
            .buttonStyle(.plain)
            .disabled(!store.canRedo)
            .accessibilityLabel("다시 실행")

            Button {
                store.showLayers = true
            } label: {
                Label("레이어", systemImage: "rectangle.stack.fill")
                    .font(dFont(17))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color(hex: "#e8a317")))
                    .background(Capsule().fill(Color(hex: "#c4840f")).offset(y: 3))
            }
            .buttonStyle(.plain)

            Button {
                store.prepareShare()
            } label: {
                Label("저장", systemImage: "square.and.arrow.down")
                    .font(dFont(17))
                    .foregroundColor(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(Capsule().fill(Color(hex: "#6aa84f")))
                    .background(Capsule().fill(Color(hex: "#4e8a38")).offset(y: 3))
            }
            .buttonStyle(.plain)
        }
    }
}

// MARK: - 확대 버튼

struct DrawingZoomControls: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        VStack(spacing: 10) {
            zoomBtn("plus.magnifyingglass", "크게 보기") { store.zoomBy(1.35) }
            zoomBtn("minus.magnifyingglass", "작게 보기") { store.zoomBy(1 / 1.35) }
            zoomBtn("arrow.counterclockwise", "원래 크기") { store.resetView() }
        }
    }

    private func zoomBtn(_ icon: String, _ label: String, _ action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 22, weight: .bold))
                .foregroundColor(.ink)
                .frame(width: 52, height: 52)
                .background(Circle().fill(Color.white.opacity(0.94)))
                .shadow(color: .black.opacity(0.16), radius: 3, y: 2)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

// MARK: - 도구 버튼

struct DrawToolButton: View {
    let icon: String
    let label: String
    var on = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 2) {
                Image(systemName: icon).font(.system(size: 22, weight: .semibold))
                Text(label).font(dFont(13))
            }
            .frame(minWidth: 58, minHeight: 54)
            .foregroundColor(on ? .ink : .soft)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(on ? Color.card : Color.clear)
                    .shadow(color: .black.opacity(on ? 0.12 : 0), radius: 0, y: 2)
            )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

struct DrawingBrushRow: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        HStack(spacing: 4) {
            ForEach(DrawBrush.allCases) { b in
                DrawToolButton(icon: b.symbol, label: b.title, on: store.brush == b) {
                    store.pickBrush(b)
                }
            }
        }
    }
}

struct DrawingSizeRow: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        HStack(spacing: 6) {
            Text("굵기").font(dFont(14)).foregroundColor(.soft)
            ForEach(DrawingStore.sizes, id: \.self) { s in
                Button {
                    store.size = s
                } label: {
                    Circle()
                        .fill(Color(hex: store.brush == .eraser ? "#9e9e9e" : store.color))
                        .frame(width: 6 + s * 0.55, height: 6 + s * 0.55)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(store.size == s ? Color.card : Color.clear))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("굵기 \(Int(s))")
            }
        }
    }
}

struct DrawingOpacityRow: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        HStack(spacing: 10) {
            Text("진하기").font(dFont(14)).foregroundColor(.soft)
            Slider(value: $store.opacity, in: 0.15...1)
                .tint(Color(hex: store.color))
            Text("\(Int(store.opacity * 100))%")
                .font(dFont(14))
                .foregroundColor(.ink)
                .frame(width: 44, alignment: .trailing)
        }
        .padding(.horizontal, 4)
    }
}

struct DrawingActionRow: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        HStack(spacing: 6) {
            DrawToolButton(icon: "doc", label: "새 종이") {
                store.confirmClear = true
            }
            DrawToolButton(icon: "rectangle.fill", label: "도화지") {
                store.showPaperColors = true
            }
            DrawToolButton(icon: "eyedropper", label: "색 고르기") {
                store.showColorPicker = true
            }
        }
    }
}

// MARK: - 색 팔레트

struct DrawingPencilButton: View {
    @ObservedObject var store: DrawingStore
    let name: String
    let hex: String

    var body: some View {
        Button {
            store.pickColor(hex)
        } label: {
            PencilView(color: Color(hex: hex), selected: store.color == hex && store.brush != .eraser)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(name)
    }
}

// MARK: - 세로 / 가로 도구창

struct DrawingBottomTray: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        VStack(spacing: 6) {
            ScrollView(.horizontal, showsIndicators: false) {
                DrawingBrushRow(store: store)
                    .padding(.horizontal, 10)
            }
            HStack {
                DrawingSizeRow(store: store)
                Spacer(minLength: 8)
                DrawingActionRow(store: store)
            }
            .padding(.horizontal, 10)
            if store.brush != .eraser {
                DrawingOpacityRow(store: store)
                    .padding(.horizontal, 10)
            }
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 4) {
                    ForEach(DrawingStore.pencils, id: \.hex) { p in
                        DrawingPencilButton(store: store, name: p.name, hex: p.hex)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.top, 12)
            }
            .frame(height: 100)
            .clipped()
        }
        .padding(.top, 8)
        .padding(.bottom, 4)
        .frame(maxWidth: .infinity)
        .background(
            Color.desk
                .overlay(alignment: .top) { Color.deskEdge.frame(height: 3) }
                .ignoresSafeArea(edges: .bottom)
        )
    }
}

struct DrawingSidePanel: View {
    @ObservedObject var store: DrawingStore

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 4), count: 3), spacing: 6) {
                    ForEach(DrawBrush.allCases) { b in
                        DrawToolButton(icon: b.symbol, label: b.title, on: store.brush == b) {
                            store.pickBrush(b)
                        }
                    }
                }
                DrawingSizeRow(store: store)
                if store.brush != .eraser {
                    DrawingOpacityRow(store: store)
                }
                DrawingActionRow(store: store)
                LazyVGrid(columns: Array(repeating: GridItem(.fixed(46), spacing: 2), count: 5), spacing: 0) {
                    ForEach(DrawingStore.pencils, id: \.hex) { p in
                        DrawingPencilButton(store: store, name: p.name, hex: p.hex)
                    }
                }
                .padding(.top, 8)
                .padding(.bottom, 24)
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

// MARK: - 레이어 시트

struct DrawingLayersSheet: View {
    @ObservedObject var store: DrawingStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                ForEach(Array(store.doc.layers.enumerated().reversed()), id: \.element.id) { _, layer in
                    let index = store.doc.layers.firstIndex(where: { $0.id == layer.id }) ?? 0
                    HStack(spacing: 12) {
                        Button {
                            store.toggleVisibility(layer.id)
                        } label: {
                            Image(systemName: layer.visible ? "eye.fill" : "eye.slash")
                                .font(.system(size: 22, weight: .semibold))
                                .foregroundColor(layer.visible ? .ink : .soft)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(layer.visible ? "숨기기" : "보이기")

                        Button {
                            store.selectLayer(layer.id)
                            dismiss()
                        } label: {
                            HStack {
                                Text(layer.name)
                                    .font(dFont(20))
                                    .foregroundColor(.ink)
                                if layer.id == store.doc.activeLayerID {
                                    Text("그리는 중")
                                        .font(dFont(14))
                                        .foregroundColor(Color(hex: "#e8a317"))
                                }
                                Spacer()
                            }
                            .padding(.vertical, 8)
                        }
                        .buttonStyle(.plain)

                        VStack(spacing: 4) {
                            Button {
                                store.moveLayer(from: index, to: index + 1)
                            } label: {
                                Image(systemName: "chevron.up")
                                    .font(.system(size: 16, weight: .bold))
                                    .frame(width: 36, height: 28)
                            }
                            .buttonStyle(.plain)
                            .disabled(index >= store.doc.layers.count - 1)

                            Button {
                                store.moveLayer(from: index, to: index - 1)
                            } label: {
                                Image(systemName: "chevron.down")
                                    .font(.system(size: 16, weight: .bold))
                                    .frame(width: 36, height: 28)
                            }
                            .buttonStyle(.plain)
                            .disabled(index <= 0)
                        }
                        .foregroundColor(.soft)
                    }
                    .listRowBackground(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(layer.id == store.doc.activeLayerID ? Color(hex: "#fff3d6") : Color.card)
                            .padding(.vertical, 2)
                    )
                }
            }
            .listStyle(.plain)
            .background(Color.deskBG)
            .navigationTitle("레이어")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }.font(dFont(18))
                }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack(spacing: 16) {
                        Button {
                            store.deleteActiveLayer()
                        } label: {
                            Image(systemName: "trash")
                        }
                        .disabled(store.doc.layers.count <= 1)
                        .accessibilityLabel("레이어 지우기")

                        Button {
                            store.addLayer()
                        } label: {
                            Image(systemName: "plus.circle.fill")
                                .foregroundColor(Color(hex: "#e8a317"))
                        }
                        .accessibilityLabel("레이어 추가")
                    }
                    .font(.system(size: 22, weight: .semibold))
                }
            }
        }
    }
}

// MARK: - 자유 색상 / 도화지 색

struct DrawingFreeColorSheet: View {
    @ObservedObject var store: DrawingStore
    @Environment(\.dismiss) private var dismiss
    @State private var picked = Color.red

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Text("원하는 색을 골라 보세요")
                    .font(dFont(24, .heavy))
                    .foregroundColor(.ink)
                ColorPicker("색", selection: $picked, supportsOpacity: false)
                    .labelsHidden()
                    .scaleEffect(1.6)
                    .frame(height: 120)
                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(picked)
                    .frame(height: 80)
                    .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.black.opacity(0.1), lineWidth: 2))
                Button {
                    store.pickColor(picked.hexString)
                    dismiss()
                } label: {
                    Text("이 색으로 그릴래요")
                        .font(dFont(22, .heavy))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 16)
                        .background(Capsule().fill(Color(hex: "#e8a317")))
                }
                .buttonStyle(.plain)
                Spacer()
            }
            .padding(28)
            .background(Color.deskBG.ignoresSafeArea())
            .navigationTitle("색 고르기")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }.font(dFont(18))
                }
            }
            .onAppear { picked = Color(hex: store.color) }
        }
    }
}

struct DrawingPaperSheet: View {
    @ObservedObject var store: DrawingStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(alignment: .leading, spacing: 18) {
                Text("도화지 색을 골라 보세요")
                    .font(dFont(24, .heavy))
                    .foregroundColor(.ink)
                LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 14)], spacing: 14) {
                    ForEach(DrawingStore.paperColors, id: \.hex) { c in
                        Button {
                            store.setPaper(c.hex)
                            dismiss()
                        } label: {
                            VStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 16, style: .continuous)
                                    .fill(Color(hex: c.hex))
                                    .frame(height: 72)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(store.doc.background == c.hex ? Color(hex: "#e8a317") : Color.black.opacity(0.12),
                                                    lineWidth: store.doc.background == c.hex ? 4 : 1)
                                    )
                                Text(c.name).font(dFont(16)).foregroundColor(.ink)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
                Spacer()
            }
            .padding(24)
            .background(Color.deskBG.ignoresSafeArea())
            .navigationTitle("도화지")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }.font(dFont(18))
                }
            }
        }
    }
}

// MARK: - 저장·공유

struct DrawingShareSheet: View {
    let image: UIImage
    @ObservedObject var store: DrawingStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                Text("그림을 저장할까요?")
                    .font(dFont(26, .heavy))
                    .foregroundColor(.ink)
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 360)
                    .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .shadow(color: .black.opacity(0.15), radius: 8, y: 4)
                HStack(spacing: 14) {
                    Button {
                        store.saveToPhotos(image)
                        dismiss()
                    } label: {
                        Label("사진에 저장", systemImage: "photo")
                            .font(dFont(20))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color(hex: "#6aa84f")))
                    }
                    .buttonStyle(.plain)

                    Button {
                        sharePNG(image)
                    } label: {
                        Label("보내기", systemImage: "square.and.arrow.up")
                            .font(dFont(20))
                            .foregroundColor(.ink)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Color(hex: "#efe0c8")))
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }
            .padding(24)
            .background(Color.deskBG.ignoresSafeArea())
            .navigationTitle("저장")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("닫기") { dismiss() }.font(dFont(18))
                }
            }
        }
    }

    private func sharePNG(_ image: UIImage) {
        guard let data = image.pngData() else { return }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("taeri-drawing.png")
        try? data.write(to: url)
        let av = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.windows.first(where: { $0.isKeyWindow })?.rootViewController
            ?? scene.windows.first?.rootViewController {
            var presenter = root
            while let shown = presenter.presentedViewController { presenter = shown }
            if let pop = av.popoverPresentationController {
                pop.sourceView = presenter.view
                pop.sourceRect = CGRect(x: presenter.view.bounds.midX, y: presenter.view.bounds.midY, width: 1, height: 1)
            }
            presenter.present(av, animated: true)
        }
    }
}

// MARK: - Color → hex

extension Color {
    /// 고른 색을 #RRGGBB 글자로 바꿔요
    var hexString: String {
        let ui = UIColor(self)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        guard ui.getRed(&r, green: &g, blue: &b, alpha: &a) else { return "#e53935" }
        return String(format: "#%02X%02X%02X", Int(r * 255), Int(g * 255), Int(b * 255))
    }
}
