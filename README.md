# Whiteboard

A lightweight macOS menubar annotation app. Click the arrow icon in the menubar to open a floating, resizable canvas for quick sketches, annotations, and markups.

![macOS 14+](https://img.shields.io/badge/macOS-14%2B-blue) ![Swift](https://img.shields.io/badge/Swift-5.9-orange) ![License](https://img.shields.io/badge/license-MIT-green)

## Features

- **Brush** — freehand drawing with adjustable stroke width
- **Text** — click to place, type, choose from 8 curated fonts and adjustable size
- **Arrow** — drag to draw arrows with arrowheads; reversible direction (persistent toggle)
- **Rectangle / Oval** — drag to draw outlined shapes
- **Select tool** — click to select any annotation, drag to reposition, edit color/width/font live
- **Color palette** — 10 preset colors, applied to new or selected annotations
- **Image drop** — drag an image from Finder onto the canvas to use as a background (canvas auto-resizes)
- **Save to Desktop** — exports the canvas as a timestamped PNG
- **Launch at login** — optional, toggleable from the bottom bar
- **Resizable & persistent** — window size and position remembered across sessions
- **Menubar-only** — no dock icon, right-click the menubar icon to quit

## Install

### From source

Requires **macOS 14+** and **Swift 5.9+** (included with Xcode 15).

```bash
git clone https://github.com/noesclavo/whiteboard.git
cd whiteboard/Whiteboard
make install
```

Then launch from `~/Applications/Whiteboard.app`, or:

```bash
open ~/Applications/Whiteboard.app
```

### Build targets

| Command | Description |
|---|---|
| `make build` | Compile release binary |
| `make run` | Build and run directly |
| `make app` | Bundle into `Whiteboard.app` |
| `make install` | Install to `~/Applications` |
| `make clean` | Remove build artifacts |

## Architecture

SwiftUI app built with Swift Package Manager (no Xcode project needed). Modeled after the [Spotify-Overlay](https://github.com/noesclavo/Spotify-Overlay) widget pattern.

| File | Purpose |
|---|---|
| `WhiteboardApp.swift` | App entry, `NSPanel` window setup, menubar icon |
| `ContentView.swift` | Main layout: drag handle + toolbar + canvas + bottom bar |
| `CanvasView.swift` | SwiftUI `Canvas` renderer, gesture handling, image drop |
| `ToolbarView.swift` | Tool buttons, color swatches, width/font controls |
| `CanvasState.swift` | Observable state: elements, selection, undo/redo |
| `DrawingElement.swift` | Tool enum + element types (stroke, text, arrow, rect, oval) |
| `SaveHelper.swift` | PNG export via `ImageRenderer` |

## License

MIT
