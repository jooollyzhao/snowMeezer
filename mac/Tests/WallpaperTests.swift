// Run in mac/ with swiftc Sources/Wallpaper*.swift Tests/WallpaperTests.swift -o /tmp/wallcheck && /tmp/wallcheck
import AppKit

@main
enum WallpaperTests {
    static func main() throws {
        let area = CGSize(width: 1280, height: 800)
        func picture(_ url: URL) -> Wallpaper.Picture? {
            Wallpaper.picture(url: url, size: area, scaling: .scaleProportionallyUpOrDown, clips: true, fill: nil)
        }

        for path in ["/System/Library/CoreServices/DefaultDesktop.heic",
                     "/System/Library/CoreServices/DefaultDesktop.jpg",
                     "/System/Library/Wallpapers/.default/DefaultAerial.heic",
                     "/System/Library/Wallpapers/.default/DefaultAerial.jpg"] {
            let url = URL(fileURLWithPath: path)
            precondition(Wallpaper.isPlaceholder(url) && picture(url) == nil)
        }
        let fm = FileManager.default
        let dir = fm.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try fm.createDirectory(at: dir, withIntermediateDirectories: true)
        defer { try? fm.removeItem(at: dir) }
        let image = dir.appendingPathComponent("DefaultDesktop.heic")
        try fm.copyItem(at: URL(fileURLWithPath: "Resources/snow.png"), to: image)
        precondition(!Wallpaper.isPlaceholder(image))
        guard let normal = picture(image), let shown = Wallpaper.render(normal) else {
            preconditionFailure("A normal static image must still be readable")
        }
        precondition(shown.width == 1280 && shown.height == 800)
        let alias = dir.appendingPathComponent("ordinary-link")
        try fm.createSymbolicLink(at: alias, withDestinationURL: image)
        precondition(picture(alias) == nil)
        let fallback = dir.appendingPathComponent("fallback-link")
        try fm.createSymbolicLink(at: fallback, withDestinationURL: URL(fileURLWithPath: "/System/Library/CoreServices/DefaultDesktop.heic"))
        precondition(picture(fallback) == nil)
        print("PASS system placeholders, static wallpaper, same-name files and skipping indirect links")
    }
}
