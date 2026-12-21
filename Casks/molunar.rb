cask "molunar" do
  version "1.0.0"
  sha256 "8c0945fffe8802d14208b4cbca0b2d48e20d9df7580658cc002629faa5d54a5d"

  url "https://github.com/fi5/MOLunar/releases/download/v#{version}/MOLunar-v#{version}.dmg"
  name "MOLunar"
  desc "Lightweight native macOS menu bar Chinese lunar calendar with holiday badges"
  homepage "https://github.com/fi5/MOLunar"

  livecheck do
    url :url
    strategy :github_latest
  end

  depends_on macos: ">= :sequoia"

  app "MOLunar.app"

  zap trash: [
    "~/Library/Application Support/MOLunar",
    "~/Library/Preferences/com.molunar.app.plist",
  ]

  caveats <<~EOS
    MOLunar is currently ad-hoc signed (no paid Apple Developer certificate).
    If macOS blocks the first launch, click "Open Anyway" in
    System Settings → Privacy & Security, or run:
      xattr -cr /Applications/MOLunar.app
  EOS
end
