import SwiftUI

struct ToolbarView: View {
    @Bindable var canvas: CanvasState

    /// Show width/font controls for the selected element type, or the current tool
    private var showWidthControls: Bool {
        if canvas.selectedElementId != nil {
            return !canvas.selectedIsText
        }
        return canvas.currentTool != .select && canvas.currentTool != .text
    }

    private var showFontControls: Bool {
        if canvas.selectedElementId != nil {
            return canvas.selectedIsText
        }
        return canvas.currentTool == .text
    }

    var body: some View {
        HStack(spacing: 6) {
            // Tool buttons
            ForEach(Tool.allCases) { tool in
                toolButton(tool)
            }

            // Arrow direction toggle (visible when arrow tool active)
            if canvas.currentTool == .arrow {
                Button {
                    canvas.arrowReversed.toggle()
                } label: {
                    Image(systemName: "arrow.left.arrow.right")
                        .font(.system(size: 10))
                        .foregroundStyle(canvas.arrowReversed ? .cyan : .white.opacity(0.4))
                        .frame(width: 22, height: 22)
                        .background(canvas.arrowReversed ? Color.cyan.opacity(0.15) : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }
                .buttonStyle(.plain)
                .help(canvas.arrowReversed ? "Arrow points to drag start" : "Arrow points to drag end")
            }

            Divider()
                .frame(height: 18)
                .opacity(0.3)

            // Color swatches
            HStack(spacing: 3) {
                ForEach(Array(CanvasState.presetColors.enumerated()), id: \.offset) { index, color in
                    Circle()
                        .fill(color)
                        .frame(width: 14, height: 14)
                        .overlay(
                            Circle()
                                .stroke(.white, lineWidth: canvas.currentColor.description == color.description ? 2 : 0)
                        )
                        .onTapGesture {
                            canvas.updateSelectedColor(color)
                        }
                }
            }

            Divider()
                .frame(height: 18)
                .opacity(0.3)

            // Brush width (for non-text elements)
            if showWidthControls {
                HStack(spacing: 4) {
                    Image(systemName: "lineweight")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Slider(
                        value: Binding(
                            get: { canvas.brushWidth },
                            set: { canvas.updateSelectedWidth($0) }
                        ),
                        in: 1...20, step: 1
                    )
                    .controlSize(.mini)
                    .frame(width: 60)
                }
            }

            // Font picker (for text elements)
            if showFontControls {
                Picker("", selection: Binding(
                    get: { canvas.fontName },
                    set: { canvas.updateSelectedFontName($0) }
                )) {
                    ForEach(CanvasState.availableFonts, id: \.name) { font in
                        Text(font.display)
                            .font(.custom(font.name, size: 12))
                            .tag(font.name)
                    }
                }
                .labelsHidden()
                .frame(width: 110)
                .controlSize(.small)

                HStack(spacing: 4) {
                    Image(systemName: "textformat.size")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                    Slider(
                        value: Binding(
                            get: { canvas.fontSize },
                            set: { canvas.updateSelectedFontSize($0) }
                        ),
                        in: 10...72, step: 1
                    )
                    .controlSize(.mini)
                    .frame(width: 50)
                    Text("\(Int(canvas.fontSize))")
                        .font(.system(size: 10, design: .monospaced))
                        .foregroundStyle(.secondary)
                        .frame(width: 22, alignment: .leading)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
    }

    private func toolButton(_ tool: Tool) -> some View {
        Button {
            if canvas.currentTool == .text && canvas.isEditingText {
                canvas.commitText()
            }
            canvas.currentTool = tool
            if tool != .select {
                canvas.selectElement(nil)
            }
        } label: {
            Image(systemName: tool.icon)
                .font(.system(size: 13))
                .foregroundStyle(canvas.currentTool == tool ? .white : .white.opacity(0.5))
                .frame(width: 28, height: 28)
                .background(canvas.currentTool == tool ? Color.white.opacity(0.2) : Color.clear)
                .clipShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
        .help(tool.label)
    }
}
