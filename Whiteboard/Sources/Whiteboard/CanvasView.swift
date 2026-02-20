import SwiftUI
import UniformTypeIdentifiers

struct CanvasView: View {
    @Bindable var canvas: CanvasState

    // Drag tracking
    @State private var dragStart: CGPoint?
    @State private var lastDragLocation: CGPoint?
    @State private var isDraggingSelection = false

    var body: some View {
        Canvas { context, size in
            // Draw background image if present
            if let nsImage = canvas.backgroundImage {
                let image = Image(nsImage: nsImage)
                let resolved = context.resolve(image)
                context.draw(resolved, in: CGRect(origin: .zero, size: size))
            }

            // Draw all committed elements
            for element in canvas.elements {
                draw(element, in: &context, size: size)
            }
            // Draw active (in-progress) element
            if let active = canvas.activeElement {
                draw(active, in: &context, size: size)
            }

            // Draw selection indicator
            if let selectedId = canvas.selectedElementId,
               let selected = canvas.elements.first(where: { $0.id == selectedId }) {
                drawSelectionHighlight(for: selected, in: &context)
            }
        }
        .background(canvas.backgroundImage == nil ? Color.black.opacity(0.35) : Color.clear)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .contentShape(Rectangle())
        .gesture(dragGesture)
        .onTapGesture { location in
            handleTap(at: location)
        }
        .overlay {
            // Inline text editing overlay
            if canvas.isEditingText {
                textEditingOverlay
            }
        }
        // Drop zone for images from Finder
        .onDrop(of: [.fileURL], isTargeted: nil) { providers in
            handleDrop(providers)
            return true
        }
        // Drop hint overlay when no background and no elements
        .overlay {
            if canvas.backgroundImage == nil && canvas.elements.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 28))
                        .foregroundStyle(.white.opacity(0.2))
                    Text("Drop an image here or start drawing")
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.2))
                }
                .allowsHitTesting(false)
            }
        }
    }

    // MARK: - Selection Highlight

    private func drawSelectionHighlight(for element: DrawingElement, in context: inout GraphicsContext) {
        let box = element.boundingBox
        let dashStyle = StrokeStyle(lineWidth: 1.5, dash: [5, 3])
        let path = Path(roundedRect: box, cornerRadius: 3)
        context.stroke(path, with: .color(.cyan.opacity(0.8)), style: dashStyle)

        // Corner handles
        let handleSize: CGFloat = 6
        let corners = [
            CGPoint(x: box.minX, y: box.minY),
            CGPoint(x: box.maxX, y: box.minY),
            CGPoint(x: box.minX, y: box.maxY),
            CGPoint(x: box.maxX, y: box.maxY),
        ]
        for corner in corners {
            let handleRect = CGRect(
                x: corner.x - handleSize / 2,
                y: corner.y - handleSize / 2,
                width: handleSize, height: handleSize
            )
            context.fill(Path(ellipseIn: handleRect), with: .color(.cyan))
        }
    }

    // MARK: - Image Drop

    private func handleDrop(_ providers: [NSItemProvider]) {
        guard let provider = providers.first else { return }
        provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { item, _ in
            guard let data = item as? Data,
                  let url = URL(dataRepresentation: data, relativeTo: nil),
                  let nsImage = NSImage(contentsOf: url) else { return }

            DispatchQueue.main.async {
                canvas.backgroundImage = nsImage
                let imageSize = nsImage.size
                NotificationCenter.default.post(
                    name: .init("WhiteboardResizeForImage"),
                    object: nil,
                    userInfo: ["size": NSSize(width: imageSize.width, height: imageSize.height)]
                )
            }
        }
    }

    // MARK: - Drag Gesture

    private var dragGesture: some Gesture {
        DragGesture(minimumDistance: 1)
            .onChanged { value in
                handleDragChanged(value)
            }
            .onEnded { value in
                handleDragEnded(value)
            }
    }

    private func handleDragChanged(_ value: DragGesture.Value) {
        let location = value.location

        switch canvas.currentTool {
        case .select:
            if lastDragLocation == nil {
                // First drag event — hit test
                if let hitId = canvas.hitTest(at: value.startLocation) {
                    canvas.selectElement(hitId)
                    isDraggingSelection = true
                } else {
                    canvas.selectElement(nil)
                    isDraggingSelection = false
                }
                lastDragLocation = value.startLocation
            } else if isDraggingSelection, let selectedId = canvas.selectedElementId,
                      let last = lastDragLocation {
                let delta = CGSize(
                    width: location.x - last.x,
                    height: location.y - last.y
                )
                canvas.moveElement(id: selectedId, by: delta)
                lastDragLocation = location
            }

        case .brush:
            if dragStart == nil {
                dragStart = value.startLocation
                let stroke = StrokeElement(
                    points: [value.startLocation, location],
                    color: canvas.currentColor,
                    width: canvas.brushWidth
                )
                canvas.activeElement = .stroke(stroke)
            } else if case .stroke(var stroke) = canvas.activeElement {
                stroke.points.append(location)
                canvas.activeElement = .stroke(stroke)
            }

        case .arrow:
            if dragStart == nil { dragStart = value.startLocation }
            let arrowStart = canvas.arrowReversed ? location : value.startLocation
            let arrowEnd = canvas.arrowReversed ? value.startLocation : location
            let arrow = ArrowElement(
                start: arrowStart,
                end: arrowEnd,
                color: canvas.currentColor,
                width: canvas.brushWidth
            )
            canvas.activeElement = .arrow(arrow)

        case .rectangle:
            if dragStart == nil { dragStart = value.startLocation }
            let rect = rectFromTwoPoints(value.startLocation, location)
            let element = RectElement(
                rect: rect,
                color: canvas.currentColor,
                width: canvas.brushWidth
            )
            canvas.activeElement = .rect(element)

        case .oval:
            if dragStart == nil { dragStart = value.startLocation }
            let rect = rectFromTwoPoints(value.startLocation, location)
            let element = OvalElement(
                rect: rect,
                color: canvas.currentColor,
                width: canvas.brushWidth
            )
            canvas.activeElement = .oval(element)

        case .text:
            break
        }
    }

    private func handleDragEnded(_ value: DragGesture.Value) {
        if canvas.currentTool == .select {
            isDraggingSelection = false
            lastDragLocation = nil
        } else {
            if let active = canvas.activeElement {
                canvas.addElement(active)
                canvas.activeElement = nil
            }
            dragStart = nil
        }
    }

    // MARK: - Tap

    private func handleTap(at location: CGPoint) {
        switch canvas.currentTool {
        case .select:
            // Tap to select/deselect
            if let hitId = canvas.hitTest(at: location) {
                canvas.selectElement(hitId)
            } else {
                canvas.selectElement(nil)
            }
        case .text:
            if canvas.isEditingText {
                canvas.commitText()
            }
            canvas.textInputPosition = location
            canvas.textInputValue = ""
            canvas.isEditingText = true
        default:
            break
        }
    }

    // MARK: - Text Editing Overlay

    private var textEditingOverlay: some View {
        TextField("", text: $canvas.textInputValue)
            .textFieldStyle(.plain)
            .font(.custom(canvas.fontName, size: canvas.fontSize))
            .foregroundStyle(canvas.currentColor)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 4)
            .padding(.vertical, 2)
            .frame(width: 240)
            .position(canvas.textInputPosition)
            .onSubmit {
                canvas.commitText()
            }
    }

    // MARK: - Rendering

    private func draw(_ element: DrawingElement, in context: inout GraphicsContext, size: CGSize) {
        switch element {
        case .stroke(let stroke):
            drawStroke(stroke, in: &context)
        case .text(let text):
            drawText(text, in: &context)
        case .arrow(let arrow):
            drawArrow(arrow, in: &context)
        case .rect(let rect):
            drawRect(rect, in: &context)
        case .oval(let oval):
            drawOval(oval, in: &context)
        }
    }

    private func drawStroke(_ stroke: StrokeElement, in context: inout GraphicsContext) {
        guard stroke.points.count >= 2 else { return }
        var path = Path()
        path.move(to: stroke.points[0])
        for i in 1..<stroke.points.count {
            path.addLine(to: stroke.points[i])
        }
        context.stroke(
            path,
            with: .color(stroke.color),
            style: StrokeStyle(lineWidth: stroke.width, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawText(_ text: TextElement, in context: inout GraphicsContext) {
        let resolved = context.resolve(
            Text(text.text)
                .font(.custom(text.fontName, size: text.fontSize))
                .foregroundColor(text.color)
        )
        context.draw(resolved, at: text.position, anchor: .center)
    }

    private func drawArrow(_ arrow: ArrowElement, in context: inout GraphicsContext) {
        var shaft = Path()
        shaft.move(to: arrow.start)
        shaft.addLine(to: arrow.end)
        context.stroke(
            shaft,
            with: .color(arrow.color),
            style: StrokeStyle(lineWidth: arrow.width, lineCap: .round)
        )

        let angle = atan2(arrow.end.y - arrow.start.y, arrow.end.x - arrow.start.x)
        let headLength: CGFloat = max(12, arrow.width * 4)
        let headAngle: CGFloat = .pi / 6

        let left = CGPoint(
            x: arrow.end.x - headLength * cos(angle - headAngle),
            y: arrow.end.y - headLength * sin(angle - headAngle)
        )
        let right = CGPoint(
            x: arrow.end.x - headLength * cos(angle + headAngle),
            y: arrow.end.y - headLength * sin(angle + headAngle)
        )

        var head = Path()
        head.move(to: left)
        head.addLine(to: arrow.end)
        head.addLine(to: right)
        context.stroke(
            head,
            with: .color(arrow.color),
            style: StrokeStyle(lineWidth: arrow.width, lineCap: .round, lineJoin: .round)
        )
    }

    private func drawRect(_ element: RectElement, in context: inout GraphicsContext) {
        let path = Path(roundedRect: element.rect, cornerRadius: 2)
        context.stroke(
            path,
            with: .color(element.color),
            style: StrokeStyle(lineWidth: element.width)
        )
    }

    private func drawOval(_ element: OvalElement, in context: inout GraphicsContext) {
        let path = Path(ellipseIn: element.rect)
        context.stroke(
            path,
            with: .color(element.color),
            style: StrokeStyle(lineWidth: element.width)
        )
    }

    // MARK: - Helpers

    private func rectFromTwoPoints(_ a: CGPoint, _ b: CGPoint) -> CGRect {
        CGRect(
            x: min(a.x, b.x),
            y: min(a.y, b.y),
            width: abs(b.x - a.x),
            height: abs(b.y - a.y)
        )
    }
}
