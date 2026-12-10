import SwiftUI
import UIKit

/// Sketchpad mode: draw on iPad with pen/brush tools, sync snapshots to the Mac.
struct SketchpadScreen: View {
    @ObservedObject var client: iPadClient
    var isActive: Bool = true
    var isFullscreen: Bool = false
    var onEnterFullscreen: (() -> Void)?
    var onExitFullscreen: (() -> Void)?

    @StateObject private var actions = SketchpadActions()
    @State private var drawingData = Data()
    @State private var lastSyncedRevision: UInt64 = 0
    @State private var syncNote: String?
    @State private var debounceTask: Task<Void, Never>?
    @State private var selectedTool: SketchToolSelection = .ink(.pen)
    @State private var selectedColorID = SketchColorSwatch.presets[0].id
    @State private var inkWidth: CGFloat = 8
    /// Fullscreen starts with chrome hidden so the canvas owns the whole screen.
    @State private var showChrome = false
    @State private var chromeHideTask: Task<Void, Never>?

    private var selectedSwatch: SketchColorSwatch {
        SketchColorSwatch.presets.first(where: { $0.id == selectedColorID })
            ?? SketchColorSwatch.presets[0]
    }

    var body: some View {
        Group {
            if isFullscreen {
                fullscreenBody
            } else {
                compactBody
            }
        }
        .onAppear {
            client.setActiveMode(.sketchpad)
            if isFullscreen {
                showChrome = false
            }
            if isActive {
                forceSync()
            }
        }
        .onChange(of: isActive) { _, active in
            if active {
                client.setActiveMode(.sketchpad)
                forceSync()
            }
        }
        .onChange(of: client.peerWantsDrawing) { _, wants in
            if wants {
                forceSync()
                client.clearDrawingRequest()
            }
        }
        .onChange(of: client.peerOnSketchpad) { _, peerSketching in
            if peerSketching, isActive {
                forceSync()
                syncNote = "Both on Sketchpad — live sync"
            }
        }
    }

    // MARK: - Compact (tab chrome)

    private var compactBody: some View {
        VStack(spacing: 10) {
            toolBar
            actionBar(includeFullscreen: true)

            Text(statusLabel)
                .font(.caption)
                .foregroundStyle(statusColor)
                .frame(maxWidth: .infinity, alignment: .leading)

            if let sendNote = client.lastSendNote {
                Text(sendNote)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            if let error = client.lastError {
                Text(error)
                    .font(.caption2)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            canvas
                .clipShape(RoundedRectangle(cornerRadius: 12))
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(.separator, lineWidth: 1)
                )
        }
    }

    // MARK: - Fullscreen — canvas fills everything; chrome is optional overlay

    private var fullscreenBody: some View {
        ZStack {
            canvas
                .ignoresSafeArea()

            // Invisible tap strip at top-right is not needed; use floating buttons only.
            VStack {
                HStack {
                    Spacer()
                    floatingControls
                }
                Spacer()
            }
            .padding(.top, 12)
            .padding(.trailing, 12)
            .allowsHitTesting(true)

            if showChrome {
                VStack {
                    Spacer()
                    compactFloatingPalette
                        .padding(.horizontal, 12)
                        .padding(.bottom, 16)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                .allowsHitTesting(true)
            }
        }
        .background(Color.white)
        .ignoresSafeArea()
        .statusBarHidden(true)
        .persistentSystemOverlays(.hidden)
    }

    private var floatingControls: some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.18)) {
                    showChrome.toggle()
                }
                if showChrome {
                    scheduleChromeAutoHide()
                } else {
                    chromeHideTask?.cancel()
                }
            } label: {
                Image(systemName: showChrome ? "xmark" : "paintpalette.fill")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .background(.ultraThinMaterial, in: Circle())

            Button {
                onExitFullscreen?()
            } label: {
                Image(systemName: "arrow.down.right.and.arrow.up.left")
                    .font(.body.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .background(.ultraThinMaterial, in: Circle())
            .accessibilityLabel("Exit fullscreen")
        }
    }

    private var compactFloatingPalette: some View {
        VStack(alignment: .leading, spacing: 10) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SketchInkKind.allCases) { kind in
                        iconToolButton(
                            systemImage: kind.systemImage,
                            selected: selectedTool == .ink(kind),
                            accessibility: kind.title
                        ) {
                            selectedTool = .ink(kind)
                            bumpChrome()
                        }
                    }
                    iconToolButton(
                        systemImage: "eraser",
                        selected: selectedTool == .eraser,
                        accessibility: "Eraser"
                    ) {
                        selectedTool = .eraser
                        bumpChrome()
                    }

                    Divider().frame(height: 28)

                    Button { actions.undo(); bumpChrome() } label: {
                        Image(systemName: "arrow.uturn.backward")
                            .frame(width: 36, height: 36)
                    }
                    Button { actions.redo(); bumpChrome() } label: {
                        Image(systemName: "arrow.uturn.forward")
                            .frame(width: 36, height: 36)
                    }
                    Button {
                        actions.clear()
                        client.sendDrawingClear()
                        drawingData = Data()
                        bumpChrome()
                    } label: {
                        Image(systemName: "trash")
                            .frame(width: 36, height: 36)
                    }
                }
            }

            HStack(spacing: 10) {
                ForEach(SketchColorSwatch.presets) { swatch in
                    Button {
                        selectedColorID = swatch.id
                        if case .eraser = selectedTool {
                            selectedTool = .ink(.pen)
                        }
                        bumpChrome()
                    } label: {
                        Circle()
                            .fill(swatch.color)
                            .frame(width: 24, height: 24)
                            .overlay(
                                Circle()
                                    .strokeBorder(
                                        selectedColorID == swatch.id ? Color.primary : Color.clear,
                                        lineWidth: 2
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                }

                Slider(value: $inkWidth, in: 2...28, step: 1)
                    .frame(maxWidth: 120)
                    .onChange(of: inkWidth) { _, _ in bumpChrome() }
            }
        }
        .padding(12)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 16))
    }

    private func iconToolButton(
        systemImage: String,
        selected: Bool,
        accessibility: String,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.body.weight(.semibold))
                .frame(width: 40, height: 40)
                .background(selected ? Color.accentColor.opacity(0.22) : Color.clear, in: Circle())
                .overlay(
                    Circle()
                        .strokeBorder(selected ? Color.accentColor : Color.clear, lineWidth: 1.5)
                )
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibility)
    }

    private func bumpChrome() {
        showChrome = true
        scheduleChromeAutoHide()
    }

    private func scheduleChromeAutoHide() {
        chromeHideTask?.cancel()
        chromeHideTask = Task {
            try? await Task.sleep(nanoseconds: 4_000_000_000)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeInOut(duration: 0.2)) {
                    showChrome = false
                }
            }
        }
    }

    private var canvas: some View {
        SketchpadView(
            actions: actions,
            drawingData: $drawingData,
            tool: selectedTool,
            inkColor: selectedSwatch.uiColor,
            inkWidth: inkWidth,
            onDrawingChanged: { data, strokeCount in
                drawingData = data
                scheduleSync(data: data, strokeCount: strokeCount)
            }
        )
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var toolBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(SketchInkKind.allCases) { kind in
                        toolButton(
                            title: kind.title,
                            systemImage: kind.systemImage,
                            selected: selectedTool == .ink(kind)
                        ) {
                            selectedTool = .ink(kind)
                        }
                    }
                    toolButton(
                        title: "Eraser",
                        systemImage: "eraser",
                        selected: selectedTool == .eraser
                    ) {
                        selectedTool = .eraser
                    }
                }
            }

            HStack(spacing: 10) {
                ForEach(SketchColorSwatch.presets) { swatch in
                    Button {
                        selectedColorID = swatch.id
                        if case .eraser = selectedTool {
                            selectedTool = .ink(.pen)
                        }
                    } label: {
                        Circle()
                            .fill(swatch.color)
                            .frame(width: 26, height: 26)
                            .overlay(
                                Circle()
                                    .strokeBorder(
                                        selectedColorID == swatch.id ? Color.primary : Color.clear,
                                        lineWidth: 2
                                    )
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(swatch.id)
                }

                Spacer(minLength: 8)

                Text("Size")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Slider(value: $inkWidth, in: 2...28, step: 1)
                    .frame(maxWidth: 140)
                Text("\(Int(inkWidth))")
                    .font(.caption.monospacedDigit())
                    .frame(width: 22, alignment: .trailing)
            }
        }
        .padding(10)
        .background(.quaternary.opacity(0.35), in: RoundedRectangle(cornerRadius: 12))
    }

    private func actionBar(includeFullscreen: Bool) -> some View {
        HStack(spacing: 10) {
            Button("Undo") { actions.undo() }
            Button("Redo") { actions.redo() }
            Button("Clear") {
                actions.clear()
                client.sendDrawingClear()
                drawingData = Data()
                syncNote = client.isConnected ? "Cleared on Mac" : "Cleared"
            }
            Button("Sync now") {
                forceSync()
            }
            .buttonStyle(.borderedProminent)
            .disabled(!client.isConnected)

            if includeFullscreen {
                Button {
                    onEnterFullscreen?()
                } label: {
                    Label("Fullscreen", systemImage: "arrow.up.left.and.arrow.down.right")
                }
            }
            Spacer()
        }
        .buttonStyle(.bordered)
    }

    private func toolButton(
        title: String,
        systemImage: String,
        selected: Bool,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Label(title, systemImage: systemImage)
                .font(.subheadline.weight(.medium))
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(selected ? Color.accentColor.opacity(0.18) : Color.clear, in: Capsule())
                .overlay(
                    Capsule()
                        .strokeBorder(selected ? Color.accentColor : Color.secondary.opacity(0.35), lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private var statusLabel: String {
        if let syncNote { return syncNote }
        if client.isConnected, client.peerOnSketchpad {
            return "Live sync — Mac is also on Sketchpad"
        }
        if client.isConnected {
            return "Connected — draw with Pen / Pencil / Marker / Brush"
        }
        return "Connect to a Mac to sync"
    }

    private var statusColor: Color {
        if client.isConnected, client.peerOnSketchpad { return .green }
        return client.isConnected ? Color.secondary : Color.orange
    }

    private func scheduleSync(data: Data, strokeCount: Int) {
        debounceTask?.cancel()
        let delay: UInt64 = client.peerOnSketchpad ? 180_000_000 : 350_000_000
        debounceTask = Task {
            try? await Task.sleep(nanoseconds: delay)
            guard !Task.isCancelled else { return }
            await MainActor.run {
                pushSync(data: data, strokeCount: strokeCount)
            }
        }
    }

    private func forceSync() {
        debounceTask?.cancel()
        if let exported = actions.exportDrawing() {
            drawingData = exported.0
            pushSync(data: exported.0, strokeCount: exported.1)
        } else {
            pushSync(data: drawingData, strokeCount: 0)
        }
    }

    private func pushSync(data: Data, strokeCount: Int) {
        lastSyncedRevision &+= 1
        let revision = lastSyncedRevision
        guard client.isConnected else {
            syncNote = "Local only · connect Mac to sync"
            return
        }
        let ok = client.sendDrawingSnapshot(
            revision: revision,
            drawingData: data,
            strokeCount: strokeCount
        )
        if ok {
            syncNote = client.peerOnSketchpad
                ? "Live sync r\(revision) · \(strokeCount) stroke(s)"
                : "Syncing r\(revision) · \(strokeCount) stroke(s) · \(data.count) bytes"
        } else {
            syncNote = "Sync failed — check connection error"
        }
    }
}
