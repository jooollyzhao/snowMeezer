import AppKit

// Run to read a wallpaper for the app proper: it does only that, and quits.
if CommandLine.arguments.count > 1, CommandLine.arguments[1] == Wallpaper.readArgument {
    Wallpaper.readForAnotherRun(Array(CommandLine.arguments.dropFirst(2)))
    exit(0)
}

let app = NSApplication.shared
#if DIAGNOSTICS
if CommandLine.arguments.contains("--check-dock") { ScreenSnow.checkDockHandoff(); exit(0) }
if CommandLine.arguments.contains("--check-login-item") { LoginItem.checkMenu(); exit(0) }
if CommandLine.arguments.contains("--journeys") { JourneyTests.run();exit(0) }
if CommandLine.arguments.contains("--studio") {
    TestRender.checkEyes()
    Studio.costumes()
    try! Studio.preview(movie:CommandLine.arguments.contains("--movie"))
    exit(0)
}
if CommandLine.arguments.contains("--art") {
    TestRender.art()
    exit(0)
}
#endif
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.accessory)
app.run()
