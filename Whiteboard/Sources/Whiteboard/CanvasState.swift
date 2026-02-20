import SwiftUI
import AppKit

@Observable
final class CanvasState {
    // Current tool settings
    var currentTool: Tool = .brush
    var currentColor: Color = .white
    var brushWidth: CGFloat = 3.0
    var fontSize: CGFloat = 18.0
    var fontName: String = "SF Pro"
    var arrowReversed: Bool = UserDefaults.standard.bool(forKey: "arrowReversed") {
        didSet { UserDefaults.standard.set(arrowReversed, forKey: "arrowReversed") }
    }

    // Background image (from drag & drop)
    var backgroundImage: NSImage?

    // Element storage
    var elements: [DrawingElement] = []
    var activeElement: DrawingElement?

    // Selection
    var selectedElementId: UUID?

    // Undo/redo
    private var undoStack: [DrawingElement] = []

    // Text input state
    var isEditingText = false
    var textInputPosition: CGPoint = .zero
    var textInputValue: String = ""

    // Available fonts
    static let availableFonts: [(name: String, display: String)] = [
        ("SF Pro", "SF Pro"),
        ("SF Mono", "SF Mono"),
        ("Helvetica Neue", "Helvetica Neue"),
        ("Georgia", "Georgia"),
        ("Menlo", "Menlo"),
        ("Avenir Next", "Avenir Next"),
        ("Courier New", "Courier New"),
        ("Futura", "Futura"),
    ]

    // Preset colors for the palette
    static let presetColors: [Color] = [
        .white,
        Color(.sRGB, red: 1, green: 0.25, blue: 0.25),   // red
        Color(.sRGB, red: 1, green: 0.58, blue: 0),       // orange
        Color(.sRGB, red: 1, green: 0.9, blue: 0.2),      // yellow
        Color(.sRGB, red: 0.3, green: 0.85, blue: 0.4),   // green
        Color(.sRGB, red: 0.3, green: 0.8, blue: 1),      // cyan
        Color(.sRGB, red: 0.3, green: 0.5, blue: 1),      // blue
        Color(.sRGB, red: 0.65, green: 0.35, blue: 1),    // purple
        Color(.sRGB, red: 1, green: 0.4, blue: 0.7),      // pink
        Color(.sRGB, red: 0.15, green: 0.15, blue: 0.15), // dark
    ]

    // MARK: - Actions

    func addElement(_ element: DrawingElement) {
        elements.append(element)
        undoStack.removeAll()
    }

    func undo() {
        guard let last = elements.popLast() else { return }
        undoStack.append(last)
        if selectedElementId == last.id { selectedElementId = nil }
    }

    func redo() {
        guard let last = undoStack.popLast() else { return }
        elements.append(last)
    }

    func clear() {
        undoStack.removeAll()
        elements.removeAll()
        backgroundImage = nil
        selectedElementId = nil
    }

    var canUndo: Bool { !elements.isEmpty }
    var canRedo: Bool { !undoStack.isEmpty }

    // MARK: - Selection & Movement

    /// The currently selected element, if any.
    var selectedElement: DrawingElement? {
        guard let id = selectedElementId else { return nil }
        return elements.first(where: { $0.id == id })
    }

    /// Whether the selected element is a text element.
    var selectedIsText: Bool {
        if case .text = selectedElement { return true }
        return false
    }

    /// Hit test in reverse order (topmost element first). Returns element ID if hit.
    func hitTest(at point: CGPoint) -> UUID? {
        for element in elements.reversed() {
            if element.boundingBox.contains(point) {
                return element.id
            }
        }
        return nil
    }

    /// Select an element and load its properties into the toolbar.
    func selectElement(_ id: UUID?) {
        selectedElementId = id
        guard let id, let element = elements.first(where: { $0.id == id }) else { return }
        switch element {
        case .stroke(let s):
            currentColor = s.color
            brushWidth = s.width
        case .text(let t):
            currentColor = t.color
            fontSize = t.fontSize
            fontName = t.fontName
        case .arrow(let a):
            currentColor = a.color
            brushWidth = a.width
        case .rect(let r):
            currentColor = r.color
            brushWidth = r.width
        case .oval(let o):
            currentColor = o.color
            brushWidth = o.width
        }
    }

    /// Move an element by a delta offset.
    func moveElement(id: UUID, by delta: CGSize) {
        guard let index = elements.firstIndex(where: { $0.id == id }) else { return }
        elements[index] = elements[index].offset(by: delta)
    }

    /// Update the color of the selected element.
    func updateSelectedColor(_ color: Color) {
        currentColor = color
        guard let id = selectedElementId,
              let index = elements.firstIndex(where: { $0.id == id }) else { return }
        switch elements[index] {
        case .stroke(var s): s.color = color; elements[index] = .stroke(s)
        case .text(var t):   t.color = color; elements[index] = .text(t)
        case .arrow(var a):  a.color = color; elements[index] = .arrow(a)
        case .rect(var r):   r.color = color; elements[index] = .rect(r)
        case .oval(var o):   o.color = color; elements[index] = .oval(o)
        }
    }

    /// Update the stroke width of the selected element (non-text).
    func updateSelectedWidth(_ width: CGFloat) {
        brushWidth = width
        guard let id = selectedElementId,
              let index = elements.firstIndex(where: { $0.id == id }) else { return }
        switch elements[index] {
        case .stroke(var s): s.width = width; elements[index] = .stroke(s)
        case .arrow(var a):  a.width = width; elements[index] = .arrow(a)
        case .rect(var r):   r.width = width; elements[index] = .rect(r)
        case .oval(var o):   o.width = width; elements[index] = .oval(o)
        default: break
        }
    }

    /// Update the font name of the selected text element.
    func updateSelectedFontName(_ name: String) {
        fontName = name
        guard let id = selectedElementId,
              let index = elements.firstIndex(where: { $0.id == id }) else { return }
        if case .text(var t) = elements[index] {
            t.fontName = name
            elements[index] = .text(t)
        }
    }

    /// Update the font size of the selected text element.
    func updateSelectedFontSize(_ size: CGFloat) {
        fontSize = size
        guard let id = selectedElementId,
              let index = elements.firstIndex(where: { $0.id == id }) else { return }
        if case .text(var t) = elements[index] {
            t.fontSize = size
            elements[index] = .text(t)
        }
    }

    // MARK: - Text Commit

    func commitText() {
        guard !textInputValue.trimmingCharacters(in: .whitespaces).isEmpty else {
            isEditingText = false
            textInputValue = ""
            return
        }
        let element = TextElement(
            text: textInputValue,
            position: textInputPosition,
            fontName: fontName,
            fontSize: fontSize,
            color: currentColor
        )
        addElement(.text(element))
        isEditingText = false
        textInputValue = ""
    }
}
