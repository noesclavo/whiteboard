.PHONY: build run app install clean

build:
	swift build -c release

run: build
	.build/release/Whiteboard

app: build
	@mkdir -p Whiteboard.app/Contents/MacOS
	@mkdir -p Whiteboard.app/Contents/Resources
	@cp .build/release/Whiteboard Whiteboard.app/Contents/MacOS/
	@cp Info.plist Whiteboard.app/Contents/
	@cp AppIcon.icns Whiteboard.app/Contents/Resources/ 2>/dev/null || true
	@codesign --force --sign - Whiteboard.app 2>/dev/null || true
	@echo "Built Whiteboard.app"

install: app
	@mkdir -p ~/Applications
	@rm -rf ~/Applications/Whiteboard.app
	@cp -R Whiteboard.app ~/Applications/
	@codesign --force --sign - ~/Applications/Whiteboard.app 2>/dev/null || true
	@echo ""
	@echo "Installed to ~/Applications/Whiteboard.app"
	@echo "Launch: open ~/Applications/Whiteboard.app"

clean:
	swift package clean
	rm -rf Whiteboard.app AppIcon.icns AppIcon.iconset
