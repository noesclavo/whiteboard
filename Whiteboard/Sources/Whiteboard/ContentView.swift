import SwiftUI
import ServiceManagement

struct ContentView: View {
    @Bindable var canvas: CanvasState
    @State private var showSaveToast = false
    @State private var canvasSize: CGSize = .zero
    @State private var launchAtLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        VStack(spacing: 0) {
            // Draggable title bar
            WindowDragHandle()
                .frame(height: 32)

            Divider().opacity(0.3)

            // Toolbar
            ToolbarView(canvas: canvas)

            Divider().opacity(0.3)

            // Canvas
            CanvasView(canvas: canvas)
                .overlay {
                    GeometryReader { geo in
                        Color.clear
                            .onAppear { canvasSize = geo.size }
                            .onChange(of: geo.size) { _, newSize in
                                canvasSize = newSize
                            }
                    }
                }

            Divider().opacity(0.3)

            // Bottom bar
            HStack(spacing: 10) {
                Button { canvas.undo() } label: {
                    Image(systemName: "arrow.uturn.backward")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .disabled(!canvas.canUndo)
                .foregroundStyle(canvas.canUndo ? .white.opacity(0.8) : .white.opacity(0.25))
                .help("Undo")

                Button { canvas.redo() } label: {
                    Image(systemName: "arrow.uturn.forward")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .disabled(!canvas.canRedo)
                .foregroundStyle(canvas.canRedo ? .white.opacity(0.8) : .white.opacity(0.25))
                .help("Redo")

                Button { canvas.clear() } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "trash")
                            .font(.system(size: 12))
                        Text("Clear")
                            .font(.system(size: 11))
                    }
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white.opacity(0.6))
                .help("Clear canvas")

                Button { save() } label: {
                    Text("Save")
                        .font(.system(size: 11))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.white.opacity(0.6))
                .help("Save to Desktop")

                // Save toast
                if showSaveToast {
                    Text("Saved ✓")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.green)
                        .transition(.opacity.combined(with: .scale))
                }

                Spacer()

                Button { toggleLaunchAtLogin() } label: {
                    Label(
                        "Startup",
                        systemImage: launchAtLogin ? "checkmark.circle.fill" : "circle"
                    )
                    .font(.system(size: 11))
                    .foregroundStyle(launchAtLogin ? .primary : .secondary)
                }
                .buttonStyle(.plain)
                .help(launchAtLogin ? "Disable launch at login" : "Enable launch at login")
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
        }
        .frame(minWidth: 320, minHeight: 300)
        .background(.ultraThinMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [.white.opacity(0.2), .white.opacity(0.05)],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.5
                )
        )
        .preferredColorScheme(.dark)
    }

    private func save() {
        Task { @MainActor in
            let success = SaveHelper.saveToDesktop(canvas: canvas, canvasSize: canvasSize)
            if success {
                withAnimation(.easeInOut(duration: 0.3)) {
                    showSaveToast = true
                }
                try? await Task.sleep(for: .seconds(2))
                withAnimation(.easeInOut(duration: 0.3)) {
                    showSaveToast = false
                }
            }
        }
    }

    private func toggleLaunchAtLogin() {
        do {
            if launchAtLogin {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            launchAtLogin = SMAppService.mainApp.status == .enabled
        } catch {
            print("Failed to update login item: \(error)")
        }
    }
}

// MARK: - Window Drag Handle (NSView-based for reliable dragging)

struct WindowDragHandle: NSViewRepresentable {
    func makeNSView(context: Context) -> DragAreaView {
        let view = DragAreaView()
        return view
    }

    func updateNSView(_ nsView: DragAreaView, context: Context) {}
}

final class DragAreaView: NSView {
    override func draw(_ dirtyRect: NSRect) {
        // Draw a subtle grip indicator
        guard let ctx = NSGraphicsContext.current?.cgContext else { return }
        ctx.setFillColor(NSColor.white.withAlphaComponent(0.15).cgColor)
        let gripWidth: CGFloat = 36
        let gripHeight: CGFloat = 4
        let gripRect = CGRect(
            x: (bounds.width - gripWidth) / 2,
            y: (bounds.height - gripHeight) / 2,
            width: gripWidth,
            height: gripHeight
        )
        let path = CGPath(roundedRect: gripRect, cornerWidth: 2, cornerHeight: 2, transform: nil)
        ctx.addPath(path)
        ctx.fillPath()
    }

    override func mouseDown(with event: NSEvent) {
        window?.performDrag(with: event)
    }
}
