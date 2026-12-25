import AppKit
import MetalKit

final class AppDelegate: NSObject, NSApplicationDelegate, NSMenuDelegate {
    private var device: MTLDevice!
    private var screens: [ScreenSnow] = []
    private let displays = Displays()
    private var surfaces: Surfaces = []
    private var thaws = true
    private var behindWindows = false
    private var snowfallHeld = false
    private var halloween = false
    private var newYear = false
    private var statusItem: NSStatusItem!
    private let loginItem = LoginItem()
    private let intensitySlider = MenuSlider(range: 0...1)
    private let opacitySlider = MenuSlider(range: Preferences.opacityRange, captioned: false)
    private var opacityItem: NSMenuItem!
    private let opacityRow = MenuDisclosure()
    private var opacitySliderItem: NSMenuItem!
    private var windItem: NSMenuItem!
    private let windRow = MenuDisclosure()
    private let windPad = MenuWindPad()
    private var windPadItem: NSMenuItem!
    private let windButtons = MenuWindButtons()
    private var windButtonsItem: NSMenuItem!
    private var windIntervalItem: NSMenuItem!
    private var wanderingWind: WanderingWind? {
        didSet {
            windPad.wanderingWind = wanderingWind
            for snow in screens { snow.simulation.wanderingWind = wanderingWind }
        }
    }
    private var accumulateItem: NSMenuItem!
    private let accumulateRow = MenuDisclosure()
    private var surfacesItem: NSMenuItem!
    private let surfacePicker = SurfacePicker()
    private var meltItem: NSMenuItem!
    private var clearItem: NSMenuItem!
    private var halloweenItem: NSMenuItem!
    private var newYearItem: NSMenuItem!
    private var mixedItem: NSMenuItem!
    private var modeItems: [(item: NSMenuItem, mode: Mode)] = []
    private var maxPerformanceItem: NSMenuItem!
    private var behindWindowsItem: NSMenuItem!
    private var fullScreenItem: NSMenuItem!
    private var screenshotsItem: NSMenuItem!
    private var deepInteractionItem: NSMenuItem!
    private var observers: [NSObjectProtocol] = []
    private var screensAsleep = false
    private var paused = false
    private var pauseRow: NSMenuItem!
    private var kittenChoices = [NSMenuItem]()
    private var sizeChoices = [NSMenuItem]()
    private var volleyRow: NSMenuItem!
    private var costumeChoices = [NSMenuItem]()
    private var friendRow: NSMenuItem!
    private var playRow: NSMenuItem!
    private var routeRow: NSMenuItem!
    private var ladderRow: NSMenuItem!
    private var crowdRow: NSMenuItem!
    private var dockRow: NSMenuItem!

    private let screenshots = ScreenshotWatch()
    private var screenLocked = false
    private var sessionInactive = false
    private let power = PowerMonitor()
    private var halloweenTimer: Timer?

    func applicationDidFinishLaunching(_ notification: Notification) {
        Preferences.registerDefaults()
        if Preferences.windRandom { wanderingWind = WanderingWind(interval: Preferences.windInterval) }
        guard let device = Self.lowPowerDevice() ?? MTLCreateSystemDefaultDevice() else {
            NSApp.terminate(nil)
            return
        }
        self.device = device
        surfaces = Preferences.surfaces
        thaws = Preferences.meltSnow
        behindWindows = Preferences.behindWindows
        if !Preferences.welcomed {
            NewYear.turnOff()
            Halloween.turnOff()
            Preferences.welcomed = true
        }
        syncScreens()
        // With no display attached yet, the snow comes once one is.
        guard !screens.isEmpty || NSScreen.screens.isEmpty else {
            NSApp.terminate(nil)
            return
        }

        statusItem = makeStatusItem()
        updateStatusIcon()
        refreshHalloween()
        halloweenTimer = Timer.scheduledTimer(withTimeInterval: 60, repeats: true) { [weak self] _ in self?.refreshHalloween() }
        observeSystem()
        Marquee.enabled = Preferences.surfaces.contains(.selection)
        screenshots.stepAside = { [weak self] aside in guard let self, !self.paused else { return }; self.screens.forEach { $0.stepAside(aside) } }
        screenshots.start()
        #if DIAGNOSTICS
        if CommandLine.arguments.contains("--probe") { runProbe() }
        #endif
    }

    // MARK: - Displays

    /// One overlay per display: new displays get snow, removed ones lose theirs, the rest follow resolution changes.
    private func syncScreens() {
        let current = NSScreen.screens
        displays.update(screens: current)
        let ids = Set(current.compactMap(\.displayID))
        for gone in screens where !ids.contains(gone.displayID) { gone.close() }
        screens.removeAll { !ids.contains($0.displayID) }

        for screen in current {
            if let existing = screens.first(where: { $0.displayID == screen.displayID }) {
                existing.fit(to: screen)
            } else if let snow = ScreenSnow(screen: screen, device: device, displays: displays, surfaces: { [unowned self] in
                // The wallpaper's depth needs the windows too: a flake over one is in front of it, not in the picture.
                surfaces.union(Preferences.depth ? .wallpaper : [])
            }) {
                snow.simulation.snowfallHeld = snowfallHeld
                snow.simulation.wanderingWind = wanderingWind
                snow.simulation.snowfallReleased = { [weak self] in self?.releaseSnowfall() }
                snow.halloween = halloween
                snow.newYear = newYear
                snow.modes = Preferences.modes
                snow.maxFrameRate = Preferences.maxPerformance
                snow.activityChanged = { [weak self] in self?.updateActivity() }
                snow.apply(power.budget)
                snow.simulation.startWinter()
                screens.append(snow)
            }
        }
        if paused { for snow in screens { snow.setHiddenForPause(true) } }
        displays.snows = screens
        updateActivity()
    }

    private func releaseSnowfall() {
        snowfallHeld = false
        for snow in screens { snow.simulation.snowfallHeld = false }
    }

    // MARK: - Menu

    private func makeStatusItem() -> NSStatusItem {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

        let menu = NSMenu()
        menu.delegate = self
        menu.autoenablesItems = false

        item.button?.toolTip = "snowMeezer · 暹罗猫与初雪"
        menu.addItem(.sectionHeader(title: "snowMeezer · 降雪强度"))

        intensitySlider.changed = { [unowned self] in select(intensity: $0) }
        let intensityItem = NSMenuItem()
        intensityItem.view = intensitySlider
        menu.addItem(intensityItem)
        // Opacity is set once and left, so it folds away like Accumulate, its value on the row.
        opacityItem = menu.addItem(withTitle: tr("opacity"), action: nil, keyEquivalent: "")
        opacityItem.view = opacityRow
        opacityRow.summaryWhileOpen = true
        opacityRow.toggled = { [unowned self] in
            opacityRow.open.toggle()
            opacitySliderItem.isHidden = !opacityRow.open
        }
        opacitySlider.changed = { [unowned self] opacity in
            Preferences.fallingOpacity = opacity
            for snow in screens { snow.simulation.fallingOpacity = Float(opacity) }
            opacityRow.summary = MenuSlider.percent(opacity)
        }
        opacitySliderItem = NSMenuItem()
        opacitySliderItem.view = opacitySlider
        opacitySliderItem.isHidden = true
        menu.addItem(opacitySliderItem)
        accumulateItem = menu.addItem(withTitle: tr("accumulate"), action: nil, keyEquivalent: "")
        accumulateItem.view = accumulateRow
        accumulateRow.toggled = { [unowned self] in
            accumulateRow.open.toggle()
            surfacesItem.isHidden = !accumulateRow.open
            if !accumulateRow.open { accumulateRow.fit(accumulateItem.title, least: surfacePicker.frame.width) }
        }
        surfacesItem = NSMenuItem()
        surfacesItem.view = surfacePicker
        surfacesItem.isHidden = true
        surfacePicker.toggled = { [unowned self] surface in toggle(surface) }
        menu.addItem(surfacesItem)
        windItem = menu.addItem(withTitle: tr("wind"), action: nil, keyEquivalent: "")
        windItem.view = windRow
        windRow.summaryWhileOpen = true
        windRow.toggled = { [unowned self] in
            windRow.open.toggle()
            windPadItem.isHidden = !windRow.open
            windButtonsItem.isHidden = !windRow.open
            refreshWindInterval()
        }
        windPad.changed = { [unowned self] wind in
            Preferences.wind = wind
            for snow in screens { snow.simulation.wind = wind.vector }
            windRow.summary = wind.summary
            refreshWindReset()
        }
        windPad.stoppedWandering = { [unowned self] in wander(false) }
        windPadItem = NSMenuItem()
        windPadItem.view = windPad
        windPadItem.isHidden = true
        menu.addItem(windPadItem)
        windButtons.toggled = { [unowned self] in wander($0) }
        windButtons.reset = { [unowned self] in resetWind() }
        windButtonsItem = NSMenuItem()
        windButtonsItem.view = windButtons
        windButtonsItem.isHidden = true
        menu.addItem(windButtonsItem)
        let intervals = NSMenu()
        for interval in WanderingWind.Interval.allCases {
            let choice = add("\(interval.rawValue) 秒", #selector(chooseWindInterval(_:)), to: intervals)
            choice.tag = interval.rawValue
        }
        windIntervalItem = menu.addItem(withTitle: "换向间隔", action: nil, keyEquivalent: "")
        windIntervalItem.submenu = intervals
        refreshWindInterval()
        let modes = NSMenu()
        modes.autoenablesItems = false
        mixedItem = toggle(tr("mixed"), #selector(toggleMixed), to: modes)
        modes.addItem(.separator())
        modeItems = Mode.allCases.map { mode in
            let item = toggle(tr(mode.key), #selector(chooseMode), to: modes)
            (item.view as? MenuToggle)?.staysOpen = { Preferences.mixed }
            return (item, mode)
        }
        modes.addItem(.separator())
        halloweenItem = add(tr("halloween"), #selector(toggleHalloween), to: modes)
        newYearItem = add(tr("newyear"), #selector(toggleNewYear), to: modes)
        menu.addItem(withTitle: tr("mode"), action: nil, keyEquivalent: "").submenu = modes
        attachKittenMenu(to: menu)
        clearItem = add(tr("clear.snow"), #selector(clearSnow), to: menu)
        menu.addItem(.separator())
        let settings = NSMenu()
        settings.autoenablesItems = false
        settings.addItem(.sectionHeader(title: tr("behavior")))
        meltItem = toggle(tr("melt.snow"), #selector(toggleMeltSnow), to: settings)
        deepInteractionItem = toggle(tr("deep"), #selector(toggleDeepInteraction), to: settings)
        settings.addItem(.separator())
        settings.addItem(.sectionHeader(title: tr("display")))
        behindWindowsItem = toggle(tr("behind"), #selector(toggleBehindWindows), to: settings)
        fullScreenItem = toggle(tr("full_screen"), #selector(toggleFullScreen), to: settings)
        screenshotsItem = toggle(tr("screenshots"), #selector(toggleScreenshots), to: settings)
        maxPerformanceItem = toggle(tr("performance"), #selector(toggleMaxPerformance), to: settings)
        menu.addItem(withTitle: tr("settings"), action: nil, keyEquivalent: "").submenu = settings
        menu.addItem(loginItem.item)
        menu.addItem(withTitle: tr("quit"), action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")

        item.menu = menu
        return item
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        item.target = self
        return item
    }

    private func toggle(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let item = menu.addItem(withTitle: title, action: nil, keyEquivalent: "")
        let toggle = MenuToggle(action: action, target: self)
        toggle.fit(title)
        item.view = toggle
        return item
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        loginItem.refresh()
        refreshKittenMenu()
        intensitySlider.value = Preferences.intensity
        opacitySlider.value = Preferences.fallingOpacity
        opacityRow.summary = MenuSlider.percent(Preferences.fallingOpacity)
        opacityRow.fit(opacityItem.title, least: 0)
        refreshWindControls()
        windRow.fit(windItem.title, least: 0)
        let modes = Mode.allCases.filter(Preferences.modes.contains)
        mixedItem.state = Preferences.mixed ? .on : .off
        for (item, mode) in modeItems { item.state = modes.contains(mode) ? .on : .off }
        // Rain neither heaps up nor lies about to clear away.
        let heaps = modes.filter { $0 != .rain }
        meltItem.isHidden = heaps.isEmpty
        clearItem.isHidden = heaps.isEmpty
        meltItem.title = tr(heaps.contains(.snow) ? "melt.snow" : heaps == [.blossom] ? "melt.blossom" : "melt.autumn")
        clearItem.title = tr("clear", heaps)
        (meltItem.view as? MenuToggle)?.fit(meltItem.title)
        // Top to bottom, as they lie on the screen, the wallpaper behind them all first. Rain splashes on the ground
        // whatever it says.
        let choices: [Surfaces] = [.wallpaper, .selection, .widgets, .windows, .dock] + (heaps.isEmpty ? [] : [.ground])
        if surfacePicker.choices != choices { surfacePicker.choices = choices }
        surfacePicker.on = surfaces
        let lit = choices.filter(surfaces.contains)
        let every = lit.count == choices.count
        accumulateRow.summary = every ? tr("all") : lit.isEmpty ? tr("off") : ""
        accumulateRow.summaryIcons = every || lit.isEmpty ? [] : lit
        // Unfolded, the summary isn't shown: the menu keeps its width while the icons are switched.
        if !accumulateRow.open { accumulateRow.fit(accumulateItem.title, least: surfacePicker.frame.width) }
        meltItem.state = thaws ? .on : .off
        meltItem.isEnabled = !surfaces.isEmpty
        deepInteractionItem.state = Preferences.depth ? .on : .off
        clearItem.isEnabled = screens.contains { $0.simulation.hasSnow || $0.simulation.spriteCount > 0 }
        halloweenItem.state = Halloween.isWanted ? .on : .off
        halloweenItem.isEnabled = modes == [.snow]
        newYearItem.state = NewYear.isWanted ? .on : .off
        newYearItem.isEnabled = modes == [.snow]
        maxPerformanceItem.state = Preferences.maxPerformance ? .on : .off
        behindWindowsItem.state = behindWindows ? .on : .off
        fullScreenItem.state = Preferences.showOverFullScreen ? .on : .off
        fullScreenItem.isEnabled = !behindWindows
        screenshotsItem.state = Preferences.showInScreenshots ? .on : .off
    }

    /// Lets the wind wander on its own, or has it blow as set.
    private func wander(_ on: Bool) {
        Preferences.windRandom = on
        wanderingWind = on ? WanderingWind(interval: Preferences.windInterval) : nil
        if !on { for snow in screens { snow.simulation.wind = Preferences.wind.vector } }
        refreshWindControls()
    }

    private func refreshWindControls() {
        let on = wanderingWind != nil
        windButtons.isRandom = on
        if !on { windPad.wind = Preferences.wind }
        refreshWindInterval()
        refreshWindReset()
    }

    private func refreshWindInterval() {
        windIntervalItem.isHidden = !windRow.open || wanderingWind == nil
        guard let wanderingWind else {
            windRow.summary = Preferences.wind.summary
            return
        }
        let seconds = wanderingWind.interval.rawValue
        windRow.summary = "\(tr("random")) · \(seconds) 秒"
        windIntervalItem.title = "换向间隔 · \(seconds) 秒"
        for item in windIntervalItem.submenu?.items ?? [] {
            item.state = item.tag == seconds ? .on : .off
        }
    }

    @objc private func chooseWindInterval(_ sender: NSMenuItem) {
        guard let next = WanderingWind.Interval(rawValue: sender.tag),
              let current = wanderingWind, next != current.interval else { return }
        Preferences.windInterval = next
        wanderingWind = current.retimed(to: next, at: ProcessInfo.processInfo.systemUptime)
        refreshWindInterval()
    }

    /// Back to the default: calm, set by hand.
    private func resetWind() {
        Preferences.wind = .calm
        wander(false)
    }

    /// Reset is there only while the wind is off its default.
    private func refreshWindReset() {
        windButtons.canReset = Preferences.windRandom || Preferences.wind.strength > 0
    }

    private func select(intensity: Double) {
        Preferences.intensity = intensity
        for snow in screens { snow.simulation.intensity = Float(intensity) }
        updateStatusIcon()
    }

    private func toggle(_ surface: Surfaces) {
        surfaces.formSymmetricDifference(surface)
        Preferences.surfaces = surfaces
        for snow in screens {
            snow.simulation.accumulates = !surfaces.isEmpty
            snow.simulation.groundSettles = surfaces.contains(.ground)
            snow.picture?.frost = surfaces.contains(.wallpaper)
            snow.picture?.wanted = surfaces.contains(.wallpaper) || Preferences.depth
        }
        Marquee.enabled = surfaces.contains(.selection)
        if surfaces.isDisjoint(with: .tracked) { screens.forEach { $0.dropWindowSnow() } }
        if let menu = statusItem.menu {
            menuNeedsUpdate(menu)
            menu.items.forEach { $0.view?.needsDisplay = true }
        }
    }

    @objc private func toggleMeltSnow() {
        thaws.toggle()
        Preferences.meltSnow = thaws
        for snow in screens { snow.simulation.thaws = thaws }
    }

    @objc private func toggleDeepInteraction() {
        Preferences.depth.toggle()
        for snow in screens {
            snow.picture?.depth = Preferences.depth
            snow.picture?.wanted = surfaces.contains(.wallpaper) || Preferences.depth
        }
    }

    @objc private func clearSnow() {
        let direction = screens.first?.simulation.breezeDirection ?? -1
        let calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for snow in screens { snow.simulation.blowAway(direction: direction, calm: calm) }
    }

    @objc private func toggleBehindWindows() {
        behindWindows.toggle()
        Preferences.behindWindows = behindWindows
        for snow in screens { snow.window.behindWindows = behindWindows }
    }

    @objc private func toggleFullScreen() {
        Preferences.showOverFullScreen.toggle()
        for snow in screens { snow.overFullScreen = Preferences.showOverFullScreen }
    }

    @objc private func toggleScreenshots() {
        Preferences.showInScreenshots.toggle()
        for snow in screens {
            snow.window.showsInScreenshots = Preferences.showInScreenshots
            snow.dock.window.showsInScreenshots = Preferences.showInScreenshots
            snow.picture?.showsInScreenshots = Preferences.showInScreenshots
        }
    }

    /// Mixed, a third mode picked takes the place of the one picked before the other.
    @objc private func chooseMode(_ sender: NSMenuItem) {
        guard let mode = modeItems.first(where: { $0.item === sender })?.mode else { return }
        if Preferences.mixed {
            let mix = Preferences.mix
            guard !mix.contains(mode) else { return }
            Preferences.mix = [mix[1], mode]
        } else {
            guard mode != Preferences.mode else { return }
        }
        Preferences.mode = mode
        switchModes()
    }

    /// Mixed, the mode picked last falls along with the one picked before it; unmixed, it falls alone.
    @objc private func toggleMixed() {
        Preferences.mixed.toggle()
        let mode = Preferences.mode
        if Preferences.mixed, !Preferences.mix.contains(mode) {
            Preferences.mix = [Preferences.mix[1], mode]
        } else if Preferences.mixed {
            Preferences.mix = [Preferences.mix.first { $0 != mode } ?? .snow, mode]
        }
        switchModes()
    }

    private func switchModes() {
        refreshHalloween()
        updateStatusIcon()
        let direction = screens.first?.simulation.breezeDirection ?? -1
        let calm = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        for snow in screens { snow.simulation.switchMode(to: Preferences.modes, direction: direction, calm: calm) }
    }

    @objc private func toggleMaxPerformance() {
        setMaxPerformance(!Preferences.maxPerformance)
    }

    private func setMaxPerformance(_ on: Bool) {
        Preferences.maxPerformance = on
        for snow in screens { snow.maxFrameRate = on }
    }

    @objc private func toggleHalloween() {
        Halloween.toggle()
        refreshHalloween()
    }

    func menuWillOpen(_ menu: NSMenu) {
        guard menu === statusItem.menu else { return }
        windPad.showing = true
    }

    func menuDidClose(_ menu: NSMenu) {
        guard menu === statusItem.menu else { return }
        windPad.showing = false
    }

    @objc private func toggleNewYear() {
        NewYear.toggle()
        refreshHalloween()
    }

    private func updateStatusIcon() {
        statusItem.button?.image = Self.icon(halloween: halloween, newYear: newYear, dimmed: Preferences.intensity <= 0)
    }

    private static let symbol: [Mode: String] = [.snow: "snowflake", .autumn: "leaf", .rain: "cloud.rain"]

    /// The integrated GPU on a Mac with two: asking for the default device would wake the discrete one and hold it
    /// awake for as long as the snow falls. The devices left unused are let go before the discrete GPU powers up.
    private static func lowPowerDevice() -> MTLDevice? {
        autoreleasepool { MTLCopyAllDevices().first { $0.isLowPower } }
    }

    private static func icon(halloween: Bool, newYear: Bool, dimmed: Bool) -> NSImage? {
        let image = halloween ? Halloween.icon : newYear ? NewYear.icon : Preferences.mode == .blossom ? Blossom.icon
            : NSImage(systemSymbolName: Self.symbol[Preferences.mode] ?? "snowflake", accessibilityDescription: "snowMeezer")
        guard dimmed, let image else { return image }
        // Dimmed by hand: the button's appearsDisabled also disables the slider in its menu, so Off could not be left.
        let faded = NSImage(size: image.size, flipped: false) { rect in
            image.draw(in: rect, from: .zero, operation: .sourceOver, fraction: 0.4)
            return true
        }
        faded.isTemplate = image.isTemplate
        faded.accessibilityDescription = image.accessibilityDescription
        return faded
    }

    /// Halloween or the New Year, whichever the snow keeps now. A season that comes round puts away the other
    /// holiday turned on for every day, so only one of them is ticked.
    private func refreshHalloween() {
        if NewYear.isSeason(), NewYear.isWanted, Preferences.halloween { Preferences.halloween = false }
        if Halloween.isSeason(), Halloween.isWanted, Preferences.newYear { Preferences.newYear = false }
        let holiday = Holiday.current
        let spooky = holiday == .halloween, festive = holiday == .newYear
        guard spooky != halloween || festive != newYear else { return }
        halloween = spooky
        newYear = festive
        updateStatusIcon()
        for snow in screens {
            snow.halloween = halloween
            snow.newYear = newYear
        }
    }

    // MARK: - System

    private func observeSystem() {
        power.changed = { [unowned self] in screens.forEach { $0.apply(power.budget) } }
        let workspace = NSWorkspace.shared.notificationCenter
        let distributed = DistributedNotificationCenter.default()

        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.screensAsleep = true }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.screensAsleep = false }
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.sessionInactive = true }
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.sessionInactive = false }
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.screenLocked = true }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.screenLocked = false }
        observe(.default, NSWindow.didChangeOcclusionStateNotification) { _ in }
        observe(.default, NSApplication.didChangeScreenParametersNotification) {
            Spaces.invalidate()
            $0.syncScreens()
        }
        observe(workspace, NSWorkspace.activeSpaceDidChangeNotification) {
            Spaces.invalidate()
            $0.screens.forEach { $0.spaceChanged() }
        }
        observe(workspace, NSWorkspace.didActivateApplicationNotification) { $0.screens.forEach { $0.watchWindows() } }
    }

    private func observe(
        _ center: NotificationCenter,
        _ name: Notification.Name,
        object: AnyObject? = nil,
        _ change: @escaping (AppDelegate) -> Void
    ) {
        observers.append(center.addObserver(forName: name, object: object, queue: .main) { [weak self] _ in
            guard let self else { return }
            change(self)
            self.updateActivity()
        })
    }

    private func updateActivity() {
        let awake = !paused && !screensAsleep && !screenLocked && !sessionInactive
        for snow in screens {
            snow.occlusionChanged()
            snow.setActive(awake && !snow.givesWay && (snow.window.occlusionState.contains(.visible) || snow.fading), asleep: !awake)
        }
    }
}

extension AppDelegate {
    private func attachKittenMenu(to menu: NSMenu) {
        let cats = NSMenu()
        cats.autoenablesItems = false
        menu.addItem(withTitle: "暹罗猫和雪人", action: nil, keyEquivalent: "").submenu = cats
        dockRow = cats.addItem(withTitle: "", action:nil, keyEquivalent:"")
        dockRow.isEnabled = false
        cats.addItem(.separator())
        let counts=NSMenu()
        counts.autoenablesItems=false
        crowdRow=cats.addItem(withTitle:"猫咪总数",action:nil,keyEquivalent:"")
        crowdRow.submenu=counts
        for (i,title) in ["收起猫咪","一只","两只","三只","四只","五只","六只","七只","八只"].enumerated() {
            let row = add(title, #selector(howMany(_:)), to: counts)
            row.tag = i
            kittenChoices.append(row)
        }
        cats.addItem(.separator())
        routeRow=add("在雪地和程序坞之间走动", #selector(toggleRoutes), to:cats)
        ladderRow=add("现在搭梯子", #selector(callLadder), to:cats)
        cats.addItem(.separator())
        let outfits = NSMenu()
        outfits.autoenablesItems = false
        let different = add("每只穿不同的",#selector(dress(_:)),to:outfits)
        different.tag=11; costumeChoices.append(different)
        for (i,title) in ["冬日三件套","万圣节五套轮换","全部八套轮换","蓝围巾","圣诞帽","小驯鹿","扫帚小巫师","小幽灵","骷髅装","吸血鬼","沙漏小死神"].enumerated() {
            if i == 3 { outfits.addItem(.separator()); outfits.addItem(.sectionHeader(title:"从这套开始出场")) }
            let row = add(title,#selector(dress(_:)),to:outfits)
            row.tag = i
            costumeChoices.append(row)
        }
        cats.addItem(withTitle:"猫咪换装",action:nil,keyEquivalent:"").submenu = outfits
        let sizes = NSMenu()
        sizes.autoenablesItems = false
        for (i, title) in ["小巧", "适中", "大一点"].enumerated() {
            let row = add(title, #selector(resizeKittens(_:)), to: sizes)
            row.tag = i
            sizeChoices.append(row)
        }
        cats.addItem(withTitle: "猫咪大小", action: nil, keyEquivalent: "").submenu = sizes
        playRow = add("追指针和打雪仗", #selector(togglePlay), to: cats)
        volleyRow = add("现在扔个雪球", #selector(throwNow), to: cats)
        cats.addItem(.separator())
        friendRow = add("程序坞上的蓝围巾雪人",#selector(toggleFriend),to:cats)
        let coat = add("快铺一层雪", #selector(addSnow), to: menu)
        coat.tag = 9270
        pauseRow = add("暂停并隐藏", #selector(pauseAll), to: menu)
    }

    private func refreshKittenMenu() {
        for row in costumeChoices { row.state = KittenTroupe.look == row.tag ? .on : .off }
        friendRow.state = KittenTroupe.friend ? .on : .off
        for row in kittenChoices { row.state = KittenTroupe.count == row.tag ? .on : .off }
        for row in sizeChoices { row.state = KittenTroupe.sizing == row.tag ? .on : .off }
        let dock = screens.compactMap { $0.simulation.dockSnow }.first
        let snowing = Preferences.modes.contains(.snow)
        dockRow.title = !surfaces.contains(.dock) ? "选择「积雪位置 → 程序坞」让猫回来" : dock == nil ? "等待底部程序坞出现" : "程序坞已定位 · 积雪最高约 \(Int(dock!.top.rounded())) 点"
        let troupe=screens.first(where:{$0.simulation.dockSnow != nil})?.simulation.kittens
        routeRow.state=KittenTroupe.roam ? .on:.off
        ladderRow.isEnabled = !paused && troupe?.canTravel==true && troupe?.climbing==false
        ladderRow.title = troupe?.climbing==true ? "小猫正在搭梯子…" : "现在搭梯子"
        if KittenTroupe.roam && KittenTroupe.count>0, let troupe {
            if !troupe.canTravel { ladderRow.title="程序坞两侧空间不足" }
            else { dockRow.title="程序坞上 \(troupe.onTop) 只 · 雪地里 \(troupe.cats.count-troupe.onTop) 只 · 积雪 \(Int(dock?.top.rounded() ?? 0)) 点" }
        }
        crowdRow.title="猫咪总数 · \(KittenTroupe.count) 只"
        playRow.state = KittenTroupe.play ? .on : .off
        volleyRow.isEnabled = dock != nil && KittenTroupe.count > 0 && snowing && !paused
        pauseRow.title = paused ? "继续下雪" : "暂停并隐藏"
        statusItem.menu?.item(withTag:9270)?.isHidden = !snowing
    }
    private func changedCats() {
        for s in screens { s.simulation.kittens.reset(); s.simulation.stirred() }
    }
    @objc private func howMany(_ row: NSMenuItem) {
        KittenTroupe.count = row.tag
        if row.tag > 0 && !surfaces.contains(.dock) { toggle(.dock) }
        changedCats()
    }
    @objc private func resizeKittens(_ row: NSMenuItem) { KittenTroupe.sizing = row.tag; changedCats() }
    @objc private func dress(_ row:NSMenuItem) {
        KittenTroupe.look = row.tag
        if KittenTroupe.count == 0 { KittenTroupe.count = 1 }
        if !surfaces.contains(.dock) { toggle(.dock) }
        changedCats()
    }
    @objc private func toggleFriend() {
        KittenTroupe.friend.toggle()
        if KittenTroupe.friend && !surfaces.contains(.dock) { toggle(.dock) }
        changedCats()
    }
    @objc private func toggleRoutes() {KittenTroupe.roam.toggle();changedCats()}
    @objc private func callLadder() {
        for screen in screens where screen.simulation.kittens.canTravel {
            screen.simulation.kittens.requestLadder=true; screen.simulation.stirred()
        }
    }
    @objc private func togglePlay() { KittenTroupe.play.toggle(); changedCats() }
    @objc private func throwNow() {
        for screen in screens where screen.simulation.dockSnow != nil { screen.simulation.kittens.requestBall = true; screen.simulation.stirred() }
    }
    @objc private func addSnow() { for s in screens { s.simulation.freshCoat() } }
    @objc private func pauseAll() {
        paused.toggle()
        for s in screens { s.setHiddenForPause(paused) }
        updateActivity()
    }
}

#if DIAGNOSTICS
extension AppDelegate {
    func runProbe() {
        print("RUN:",screens.count, "screens", Preferences.surfaces.rawValue, "locale",tr("accumulate"))
        if CommandLine.arguments.contains("--routes-live") {
            KittenTroupe.count=6; KittenTroupe.look=2; KittenTroupe.roam=true
            KittenTroupe.sizing=1; KittenTroupe.friend=true;changedCats()
        }
        for sec in [1,3,5,7,9,11,13,15,17] {
            DispatchQueue.main.asyncAfter(deadline:.now()+Double(sec)) { [self] in
                menuNeedsUpdate(statusItem.menu!)
                for (i,s) in screens.enumerated() {
                    print("depth",s.picture?.debugState ?? "n/a","wallpaper",Wallpaper.asked(on:s.screen)?.url.pathExtension ?? "unavailable")
                    let m = s.simulation
                    print("screen",i,"sec",sec,"through",s.window.ignoresMouseEvents,s.dock.window.ignoresMouseEvents,"shown",s.window.isVisible,"alpha",s.window.alphaValue,"strip",s.dock.height,"visible",s.dock.window.isVisible)
                    print("snow:",m.spriteCount,"glass",m.windowSnow.count,"max",m.windowSnow.map{$0.top}.max() ?? 0,"floor",m.pileTop, "picture",m.pictureLevel)
                    if let shelf = m.dockSnow {
                        print("DOCK",shelf.base,shelf.width,"peak",shelf.top,"mean",shelf.heights.reduce(0,+)/Float(shelf.count),"cats",m.kittens.cats.count,"frame",m.kittens.frame)
                        print("TOP",m.kittens.onTop, "LOW",m.kittens.cats.count-m.kittens.onTop, "ladder",m.kittens.ladder.map{$0.descending ? "down":"up"} ?? "-", "outfits",m.kittens.cats.map{$0.outfit}, "menu",dockRow.title)
                        print("positions",m.kittens.cats.map{$0.point},"children",s.window.contentView?.subviews.compactMap{$0.layer?.sublayers?.filter{!$0.isHidden && $0.contents != nil}.count} ?? [])
                    }
                }
                if sec == 7 { addSnow();callLadder() }
                if sec == 13 && CommandLine.arguments.contains("--routes-live") {
                    howMany(kittenChoices[8])
                }
                if sec == 17 { print("end probe");NSApp.terminate(nil) }
            }
        }
    }
}
#endif
