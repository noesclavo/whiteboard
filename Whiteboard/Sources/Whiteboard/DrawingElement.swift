import SwiftUI

// MARK: - Tool Enum

enum Tool: String, CaseIterable, Identifiable {
    case select
    case brush
    case text
    case arrow
    case rectangle
    case oval

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .select:    return "cursorarrow"
        case .brush:     return "paintbrush.pointed.fill"
        case .text:      return "textformat"
        case .arrow:     return "arrow.up.right"
        case .rectangle: return "rectangle"
        case .oval:      return "oval"
        }
    }

    var label: String {
        switch self {
        case .select:    return "Select"
        case .brush:     return "Brush"
        case .text:      return "Text"
        case .arrow:     return "Arrow"
        case .rectangle: return "Rectangle"
        case .oval:      return "Oval"
        }
    }
}

// MARK: - Drawing Elements

struct StrokeElement: Identifiable {
    let id: UUID
    var points: [CGPoint]
    var color: Color
    var width: CGFloat

    init(points: [CGPoint], color: Color, width: CGFloat) {
        self.id = UUID()
        self.points = points
        self.color = color
        self.width = width
    }

    var boundingBox: CGRect {
        guard let first = points.first else { return .zero }
        var minX = first.x, minY = first.y, maxX = first.x, maxY = first.y
        for p in points {
            minX = min(minX, p.x); minY = min(minY, p.y)
            maxX = max(maxX, p.x); maxY = max(maxY, p.y)
        }
        let pad = width / 2 + 4
        return CGRect(x: minX - pad, y: minY - pad,
                      width: maxX - minX + pad * 2, height: maxY - minY + pad * 2)
    }

    func offset(by delta: CGSize) -> StrokeElement {
        var copy = self
        copy.points = points.map { CGPoint(x: $0.x + delta.width, y: $0.y + delta.height) }
        return copy
    }
}

struct TextElement: Identifiable {
    let id: UUID
    var text: String
    var position: CGPoint
    var fontName: String
    var fontSize: CGFloat
    var color: Color

    init(text: String, position: CGPoint, fontName: String, fontSize: CGFloat, color: Color) {
        self.id = UUID()
        self.text = text
        self.position = position
        self.fontName = fontName
        self.fontSize = fontSize
        self.color = color
    }

    var boundingBox: CGRect {
        let estimatedWidth = CGFloat(text.count) * fontSize * 0.6
        let estimatedHeight = fontSize * 1.3
        return CGRect(x: position.x - estimatedWidth / 2 - 4,
                      y: position.y - estimatedHeight / 2 - 4,
                      width: estimatedWidth + 8, height: estimatedHeight + 8)
    }

    func offset(by delta: CGSize) -> TextElement {
        var copy = self
        copy.position = CGPoint(x: position.x + delta.width, y: position.y + delta.height)
        return copy
    }
}

struct ArrowElement: Identifiable {
    let id: UUID
    var start: CGPoint
    var end: CGPoint
    var color: Color
    var width: CGFloat

    init(start: CGPoint, end: CGPoint, color: Color, width: CGFloat) {
        self.id = UUID()
        self.start = start
        self.end = end
        self.color = color
        self.width = width
    }

    var boundingBox: CGRect {
        let pad = width / 2 + 8
        let minX = min(start.x, end.x) - pad
        let minY = min(start.y, end.y) - pad
        let maxX = max(start.x, end.x) + pad
        let maxY = max(start.y, end.y) + pad
        return CGRect(x: minX, y: minY, width: maxX - minX, height: maxY - minY)
    }

    func offset(by delta: CGSize) -> ArrowElement {
        var copy = self
        copy.start = CGPoint(x: start.x + delta.width, y: start.y + delta.height)
        copy.end = CGPoint(x: end.x + delta.width, y: end.y + delta.height)
        return copy
    }
}

struct RectElement: Identifiable {
    let id: UUID
    var rect: CGRect
    var color: Color
    var width: CGFloat

    init(rect: CGRect, color: Color, width: CGFloat) {
        self.id = UUID()
        self.rect = rect
        self.color = color
        self.width = width
    }

    var boundingBox: CGRect {
        rect.insetBy(dx: -width / 2 - 4, dy: -width / 2 - 4)
    }

    func offset(by delta: CGSize) -> RectElement {
        var copy = self
        copy.rect = rect.offsetBy(dx: delta.width, dy: delta.height)
        return copy
    }
}

struct OvalElement: Identifiable {
    let id: UUID
    var rect: CGRect
    var color: Color
    var width: CGFloat

    init(rect: CGRect, color: Color, width: CGFloat) {
        self.id = UUID()
        self.rect = rect
        self.color = color
        self.width = width
    }

    var boundingBox: CGRect {
        rect.insetBy(dx: -width / 2 - 4, dy: -width / 2 - 4)
    }

    func offset(by delta: CGSize) -> OvalElement {
        var copy = self
        copy.rect = rect.offsetBy(dx: delta.width, dy: delta.height)
        return copy
    }
}

// MARK: - Unified Drawing Element

enum DrawingElement: Identifiable {
    case stroke(StrokeElement)
    case text(TextElement)
    case arrow(ArrowElement)
    case rect(RectElement)
    case oval(OvalElement)

    var id: UUID {
        switch self {
        case .stroke(let e): return e.id
        case .text(let e):   return e.id
        case .arrow(let e):  return e.id
        case .rect(let e):   return e.id
        case .oval(let e):   return e.id
        }
    }

    var boundingBox: CGRect {
        switch self {
        case .stroke(let e): return e.boundingBox
        case .text(let e):   return e.boundingBox
        case .arrow(let e):  return e.boundingBox
        case .rect(let e):   return e.boundingBox
        case .oval(let e):   return e.boundingBox
        }
    }

    func offset(by delta: CGSize) -> DrawingElement {
        switch self {
        case .stroke(let e): return .stroke(e.offset(by: delta))
        case .text(let e):   return .text(e.offset(by: delta))
        case .arrow(let e):  return .arrow(e.offset(by: delta))
        case .rect(let e):   return .rect(e.offset(by: delta))
        case .oval(let e):   return .oval(e.offset(by: delta))
        }
    }
}
