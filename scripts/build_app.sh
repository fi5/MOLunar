#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="MOLunar"
APP_VERSION="${APP_VERSION:-1.0.2}"
BUILD_DIR="$ROOT_DIR/build"
SWIFT_EXTRA=()
SCRATCH_ARGS=()
if [[ "${OFFLINE_BUILD:-0}" == "1" ]]; then
  # 离线版（如吾爱破解发布）：定义 OFFLINE_BUILD，产物输出到 build/offline，不影响默认开源版
  SWIFT_EXTRA=(-Xswiftc -DOFFLINE_BUILD)
  SCRATCH_ARGS=(--scratch-path "$ROOT_DIR/.build-offline")
  BUILD_DIR="$ROOT_DIR/build/offline"
  mkdir -p "$BUILD_DIR"
fi
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

echo "==> Building release binary (SwiftPM, v$APP_VERSION)..."
cd "$ROOT_DIR"
if [[ "${BUILD_UNIVERSAL:-0}" == "1" ]]; then
  echo "==> Building Universal Binary (arm64 + x86_64)..."
  swift build -c release --arch arm64 --arch x86_64 ${SCRATCH_ARGS[@]+"${SCRATCH_ARGS[@]}"} ${SWIFT_EXTRA[@]+"${SWIFT_EXTRA[@]}"}
  BIN_PATH="$(swift build -c release --arch arm64 --arch x86_64 ${SCRATCH_ARGS[@]+"${SCRATCH_ARGS[@]}"} ${SWIFT_EXTRA[@]+"${SWIFT_EXTRA[@]}"} --show-bin-path)/$APP_NAME"
else
  swift build -c release ${SCRATCH_ARGS[@]+"${SCRATCH_ARGS[@]}"} ${SWIFT_EXTRA[@]+"${SWIFT_EXTRA[@]}"}
  BIN_PATH="$(swift build -c release ${SCRATCH_ARGS[@]+"${SCRATCH_ARGS[@]}"} ${SWIFT_EXTRA[@]+"${SWIFT_EXTRA[@]}"} --show-bin-path)/$APP_NAME"
fi

if [[ ! -f "$BIN_PATH" ]]; then
  echo "ERROR: Built binary not found at $BIN_PATH" >&2
  exit 1
fi

echo "==> Packaging $APP_BUNDLE ..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
chmod +x "$MACOS_DIR/$APP_NAME"

echo "==> Generating app icon (.icns) from assets/logo.png ..."
ICONSET_DIR="$BUILD_DIR/$APP_NAME.iconset"
LOGO_PATH="$ROOT_DIR/assets/logo.png"
if [[ ! -f "$LOGO_PATH" ]]; then
  echo "ERROR: Logo not found at $LOGO_PATH" >&2
  exit 1
fi

rm -rf "$ICONSET_DIR"
mkdir -p "$ICONSET_DIR"

swift - "$LOGO_PATH" "$ICONSET_DIR" <<'SWIFT'
import AppKit

let logoPath = CommandLine.arguments[1]
let outDir = CommandLine.arguments[2]

guard let srcData = try? Data(contentsOf: URL(fileURLWithPath: logoPath)),
      let srcRep = NSBitmapImageRep(data: srcData),
      let cgSrc = srcRep.cgImage else {
    fputs("Failed to load logo image\n", stderr)
    exit(1)
}

let w = cgSrc.width
let h = cgSrc.height
let bytesPerRow = w * 4
var pixels = [UInt8](repeating: 0, count: h * bytesPerRow)

let colorSpace = CGColorSpaceCreateDeviceRGB()
guard let ctx = CGContext(
    data: &pixels,
    width: w,
    height: h,
    bitsPerComponent: 8,
    bytesPerRow: bytesPerRow,
    space: colorSpace,
    bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
) else {
    fputs("Failed to create bitmap context\n", stderr)
    exit(1)
}
ctx.draw(cgSrc, in: CGRect(x: 0, y: 0, width: w, height: h))

// Flood-fill outer white/near-white studio backdrop & soft gray shadow to transparent
func isBackground(idx: Int) -> Bool {
    let r = Int(pixels[idx])
    let g = Int(pixels[idx + 1])
    let b = Int(pixels[idx + 2])
    let mx = max(r, max(g, b))
    let mn = min(r, min(g, b))
    let chroma = mx - mn
    // Neutral light backdrop / studio drop shadow around icon
    return chroma <= 12 && mn >= 236
}

var visited = [Bool](repeating: false, count: w * h)
var queue = [Int]()
queue.reserveCapacity(w * 8)

func pushIfBg(_ x: Int, _ y: Int) {
    let p = y * w + x
    if visited[p] { return }
    let idx = p * 4
    if isBackground(idx: idx) {
        visited[p] = true
        queue.append(p)
    }
}

for x in 0..<w {
    pushIfBg(x, 0)
    pushIfBg(x, h - 1)
}
for y in 0..<h {
    pushIfBg(0, y)
    pushIfBg(w - 1, y)
}

var head = 0
while head < queue.count {
    let p = queue[head]
    head += 1
    let x = p % w
    let y = p / w
    if x > 0 { pushIfBg(x - 1, y) }
    if x + 1 < w { pushIfBg(x + 1, y) }
    if y > 0 { pushIfBg(x, y - 1) }
    if y + 1 < h { pushIfBg(x, y + 1) }
}

// Clear visited background pixels
for p in 0..<(w * h) where visited[p] {
    let idx = p * 4
    pixels[idx] = 0
    pixels[idx + 1] = 0
    pixels[idx + 2] = 0
    pixels[idx + 3] = 0
}

// Light 1px edge feathering to remove white halo
for y in 1..<(h - 1) {
    for x in 1..<(w - 1) {
        let p = y * w + x
        if visited[p] { continue }
        let touchesBg = visited[p - 1] || visited[p + 1] || visited[p - w] || visited[p + w]
        if touchesBg {
            let idx = p * 4
            let mn = min(Int(pixels[idx]), min(Int(pixels[idx + 1]), Int(pixels[idx + 2])))
            let mx = max(Int(pixels[idx]), max(Int(pixels[idx + 1]), Int(pixels[idx + 2])))
            if (mx - mn) <= 18 && mn >= 200 {
                let alpha = max(0.0, min(1.0, Double(240 - mn) / 40.0))
                pixels[idx] = UInt8(Double(pixels[idx]) * alpha)
                pixels[idx + 1] = UInt8(Double(pixels[idx + 1]) * alpha)
                pixels[idx + 2] = UInt8(Double(pixels[idx + 2]) * alpha)
                pixels[idx + 3] = UInt8(Double(pixels[idx + 3]) * alpha)
            }
        }
    }
}

guard let cleaned = ctx.makeImage() else {
    fputs("Failed to make cleaned CGImage\n", stderr)
    exit(1)
}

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

for (sz, filename) in sizes {
    let rep = NSBitmapImageRep(
        bitmapDataPlanes: nil,
        pixelsWide: sz,
        pixelsHigh: sz,
        bitsPerSample: 8,
        samplesPerPixel: 4,
        hasAlpha: true,
        isPlanar: false,
        colorSpaceName: .deviceRGB,
        bytesPerRow: 0,
        bitsPerPixel: 0
    )!
    NSGraphicsContext.saveGraphicsState()
    let gctx = NSGraphicsContext(bitmapImageRep: rep)
    gctx?.imageInterpolation = .high
    NSGraphicsContext.current = gctx
    if let drawCtx = gctx?.cgContext {
        drawCtx.draw(cleaned, in: CGRect(x: 0, y: 0, width: sz, height: sz))
    }
    NSGraphicsContext.restoreGraphicsState()

    guard let png = rep.representation(using: .png, properties: [:]) else { continue }
    let url = URL(fileURLWithPath: outDir).appendingPathComponent(filename)
    try png.write(to: url)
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
    <string>$APP_VERSION</string>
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
