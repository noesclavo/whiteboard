import SwiftUI
import AppKit

struct SaveHelper {
    /// Renders the canvas elements to a PNG and saves it to ~/Desktop.
    @MainActor
    static func saveToDesktop(canvas: CanvasState, canvasSize: CGSize) -> Bool {
        // Build an offscreen rendering of the canvas
        let renderer = ImageRenderer(
            content: CanvasRenderView(canvas: canvas)
                .frame(width: canvasSize.width, height: canvasSize.height)
                .background(Color.black.opacity(0.35))
        )

        renderer.scale = 2.0 // Retina

        guard let nsImage = renderer.nsImage else { return false }
        guard let tiff = nsImage.tiffRepresentation,
              let bitmap = NSBitmapImageRep(data: tiff),
              let png = bitmap.representation(using: .png, properties: [:])
        else { return false }

        let timestamp = ISO8601DateFormatter().string(from: Date())
            .replacingOccurrences(of: ":", with: "-")
        let filename = "Whiteboard-\(timestamp).png"
        let desktopURL = FileManager.default.homeDirectoryForCurrentUser
            .appendingPathComponent("Desktop")
            .appendingPathComponent(filename)

        do {
            try png.write(to: desktopURL)
            return true
        } catch {
            print("Save failed: \(error)")
            return false
        }
    }
}

// MARK: - Render-only canvas view (no gesture handling, used for export)

private struct CanvasRenderView: View {
    var canvas: CanvasState

    var body: some View {
        Canvas { context, size in
            // Draw background image if present
            if let nsImage = canvas.backgroundImage {
                let image = Image(nsImage: nsImage)
                let resolved = context.resolve(image)
                context.draw(resolved, in: CGRect(origin: .zero, size: size))
            }
            for element in canvas.elements {
                draw(element, in: &context)
            }
        }
    }

    private func draw(_ element: DrawingElement, in context: inout GraphicsContext) {
        switch element {
        case .stroke(let stroke):
            guard stroke.points.count >= 2 else { return }
            var path = Path()
            path.move(to: stroke.points[0])
            for i in 1..<stroke.points.count {
                path.addLine(to: stroke.points[i])
            }
            context.stroke(path, with: .color(stroke.color),
                style: StrokeStyle(lineWidth: stroke.width, lineCap: .round, lineJoin: .round))

        case .text(let text):
            let resolved = context.resolve(
                Text(text.text)
                    .font(.custom(text.fontName, size: text.fontSize))
                    .foregroundColor(text.color)
            )
            context.draw(resolved, at: text.position, anchor: .center)

        case .arrow(let arrow):
            var shaft = Path()
            shaft.move(to: arrow.start)
            shaft.addLine(to: arrow.end)
            context.stroke(shaft, with: .color(arrow.color),
                style: StrokeStyle(lineWidth: arrow.width, lineCap: .round))
            let angle = atan2(arrow.end.y - arrow.start.y, arrow.end.x - arrow.start.x)
            let headLength: CGFloat = max(12, arrow.width * 4)
            let headAngle: CGFloat = .pi / 6
            var head = Path()
            head.move(to: CGPoint(
                x: arrow.end.x - headLength * cos(angle - headAngle),
                y: arrow.end.y - headLength * sin(angle - headAngle)))
            head.addLine(to: arrow.end)
            head.addLine(to: CGPoint(
                x: arrow.end.x - headLength * cos(angle + headAngle),
                y: arrow.end.y - headLength * sin(angle + headAngle)))
            context.stroke(head, with: .color(arrow.color),
                style: StrokeStyle(lineWidth: arrow.width, lineCap: .round, lineJoin: .round))

        case .rect(let r):
            context.stroke(Path(roundedRect: r.rect, cornerRadius: 2),
                with: .color(r.color), style: StrokeStyle(lineWidth: r.width))

        case .oval(let o):
            context.stroke(Path(ellipseIn: o.rect),
                with: .color(o.color), style: StrokeStyle(lineWidth: o.width))
        }
    }
}
