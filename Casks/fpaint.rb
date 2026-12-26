cask "fpaint" do
  version :latest
  sha256 :no_check

  url "https://github.com/vteam-com/fPaint/releases/latest/download/fPaint-macos.zip"
  name "fPaint"
  desc "Free open-source painting app with brushes, layers and effects"
  homepage "https://paint.vteam.com"

  depends_on macos: ">= :monterey"

  app "fPaint.app"

  zap trash: [
    "~/Library/Application Support/com.vteam.fpaint",
    "~/Library/Caches/com.vteam.fpaint",
    "~/Library/Preferences/com.vteam.fpaint.plist",
    "~/Library/Saved Application State/com.vteam.fpaint.savedState",
  ]
end
