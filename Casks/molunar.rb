cask "molunar" do
  version "1.0.1"
  sha256 "0b1a904969037be31cc26315b09e3253456a76e24ef49e138bfd54f724a60aa3"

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
