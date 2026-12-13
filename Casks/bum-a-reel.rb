cask "bum-a-reel" do
  version "0.1.0"
  sha256 "01afaf52722bf3f5607451234a3b4af9b95aed3ae4b4a7da33e408358792ecab"

  url "https://github.com/ibizabroker/bum-a-reel/releases/download/v#{version}/BumAReel-#{version}.dmg"
  name "Bum a Reel"
  desc "Menu bar app that plays short videos in a panel under the notch"
  homepage "https://github.com/ibizabroker/bum-a-reel"

  livecheck do
    url :url
    strategy :github_latest
  end

  auto_updates true
  depends_on arch: :arm64
  depends_on macos: :sequoia

  app "Bum a Reel.app"

  uninstall quit: "com.ibizabroker.bumareel"

  zap trash: [
    "~/Library/Application Scripts/com.ibizabroker.bumareel",
    "~/Library/Application Support/com.ibizabroker.bumareel",
    "~/Library/Caches/com.ibizabroker.bumareel",
    "~/Library/Containers/com.ibizabroker.bumareel",
    "~/Library/HTTPStorages/com.ibizabroker.bumareel",
    "~/Library/Preferences/com.ibizabroker.bumareel.plist",
    "~/Library/WebKit/com.ibizabroker.bumareel",
  ]

  caveats <<~EOS
    Bum a Reel is not notarized, so macOS blocks its first launch.
    Open it once, then go to System Settings > Privacy & Security
    and click Open Anyway. Later updates install without this step.
  EOS
end
