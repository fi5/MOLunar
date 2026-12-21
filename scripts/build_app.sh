#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MOLunar"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "==> Building release binary (SwiftPM)..."
cd "$ROOT_DIR"
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"
if [[ ! -f "$BIN_PATH" ]]; then
  echo "ERROR: Built binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "==> Packaging $APP_BUNDLE ..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

echo "==> Generating minimalist app icon (.icns)..."
ICONSET_DIR="$BUILD_DIR/$APP_NAME.iconset"
rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

swift - "$ICONSET_DIR" <<'SWIFT'
import AppKit

let outDir = CommandLine.arguments[1]
let sizes: [(Int, String)] = [
    (16, "icon_16x16.png"),
    (32, "icon_16x16@2x.png"),
    (32, "icon_32x32.png"),
    (64, "icon_32x32@2x.png"),
    (128, "icon_128x128.png"),
    (256, "icon_128x128@2x.png"),
    (256, "icon_256x256.png"),
    (512, "icon_256x256@2x.png"),
    (512, "icon_512x512.png"),
    (1024, "icon_512x512@2x.png")
]

func drawIcon(size: Int) -> Data {
    let s = CGFloat(size)
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: size,
        pixelsHigh: size,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!

    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)

    let pad = s * 0.08
    let rect = NSRect(x: pad, y: pad, width: s - 2 * pad, height: s - 2 * pad)
    let radius = s * 0.22
    let bgPath = NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius)

    // Soft off-white card gradient
    let grad = NSGradient(colors: [
        NSColor(calibratedRed: 0.99, green: 0.99, blue: 0.98, alpha: 1.0),
        NSColor(calibratedRed: 0.92, green: 0.95, blue: 0.94, alpha: 1.0)
    ])!
    grad.draw(in: bgPath, angle: -90)

    // Subtle jade top bar
    NSGraphicsContext.saveGraphicsState()
    bgPath.addClip()
    let headerH = rect.height * 0.30
    let headerRect = NSRect(x: rect.minX, y: rect.maxY - headerH, width: rect.width, height: headerH)
    let headerGrad = NSGradient(colors: [
        NSColor(calibratedRed: 0.14, green: 0.58, blue: 0.51, alpha: 1.0),
        NSColor(calibratedRed: 0.11, green: 0.47, blue: 0.42, alpha: 1.0)
    ])!
    headerGrad.draw(in: headerRect, angle: -90)
    NSGraphicsContext.restoreGraphicsState()

    // Border highlight
    NSColor(calibratedWhite: 0.0, alpha: 0.08).setStroke()
    bgPath.lineWidth = max(1.0, s * 0.012)
    bgPath.stroke()

    // Crescent moon mark inside header
    let moonSize = s * 0.13
    let moonX = rect.midX - moonSize / 2
    let moonY = rect.maxY - headerH * 0.5 - moonSize / 2
    let moon = NSBezierPath(ovalIn: NSRect(x: moonX, y: moonY, width: moonSize, height: moonSize))
    NSColor.white.withAlphaComponent(0.95).setFill()
    moon.fill()
    let cutout = NSBezierPath(ovalIn: NSRect(x: moonX + moonSize * 0.32, y: moonY + moonSize * 0.16, width: moonSize * 0.85, height: moonSize * 0.85))
    NSColor(calibratedRed: 0.13, green: 0.52, blue: 0.46, alpha: 1.0).setFill()
    cutout.fill()

    // Minimalist date numeral in center
    let fontSize = s * 0.40
    let attrs: [NSAttributedString.Key: Any] = [
        .font: NSFont.systemFont(ofSize: fontSize, weight: .semibold),
        .foregroundColor: NSColor(calibratedRed: 0.12, green: 0.18, blue: 0.17, alpha: 1.0)
    ]
    let text = "15" as NSString
    let textSize = text.size(withAttributes: attrs)
    let textX = rect.midX - textSize.width / 2
    let textY = rect.minY + (rect.height - headerH - textSize.height) / 2 - s * 0.01
    text.draw(at: NSPoint(x: textX, y: textY), withAttributes: attrs)

    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .png, properties: [:])!
}

for (sz, filename) in sizes {
    let data = drawIcon(size: sz)
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(filename)
    try data.write(to: url)
}
SWIFT

iconutil -c icns "$ICONSET_DIR" -o "$RESOURCES_DIR/AppIcon.icns"
rm -rf "$ICONSET_DIR"

echo "==> Writing Info.plist ..."
cat > "$CONTENTS_DIR/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>zh_CN</string>
    <key>CFBundleExecutable</key>
    <string>$APP_NAME</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>com.molunar.app</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>$APP_NAME</string>
    <key>CFBundleDisplayName</key>
    <string>MOLunar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>1.0.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSCalendarsFullAccessUsageDescription</key>
    <string>MOLunar 需要只读访问您的系统日历，以便在月历视图和详情卡片中显示当日日程。</string>
</dict>
</plist>
EOF

echo "==> Ad-hoc code signing ..."
codesign --force --deep --sign - "$APP_BUNDLE" >/dev/null 2>&1 || true

echo "==> Done! App bundle created at: $APP_BUNDLE"
