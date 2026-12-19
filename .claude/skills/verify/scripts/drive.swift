import AppKit
import ApplicationServices

let bundleID = "com.ibizabroker.bumareel"
let panelLayer = Int(CGWindowLevelForKey(.mainMenuWindow)) + 3
let statusItemLayer = Int(CGWindowLevelForKey(.statusWindow))
let refusedLabels = ["log out", "clear data", "launch at login", "install", "skip this version"]

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data("drive: \(message)\n".utf8))
    exit(1)
}

func theApp() -> NSRunningApplication {
    let running = NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
    guard let app = running.first else { fail("Bum a Reel is not running") }
    guard running.count == 1 else { fail("\(running.count) instances are running; run `verify quit` first") }
    return app
}

struct Window {
    let id: Int
    let layer: Int
    let frame: CGRect
    let title: String
    let onScreen: Bool
}

func windows(of pid: pid_t, onScreenOnly: Bool = true) -> [Window] {
    let list = CGWindowListCopyWindowInfo(onScreenOnly ? [.optionOnScreenOnly] : [.optionAll], kCGNullWindowID) as? [[String: Any]] ?? []
    return list.compactMap { info in
        guard info[kCGWindowOwnerPID as String] as? pid_t == pid,
              let bounds = info[kCGWindowBounds as String] as? NSDictionary,
              let frame = CGRect(dictionaryRepresentation: bounds) else { return nil }
        return Window(
            id: info[kCGWindowNumber as String] as! Int, layer: info[kCGWindowLayer as String] as! Int, frame: frame,
            title: info[kCGWindowName as String] as? String ?? "", onScreen: info[kCGWindowIsOnscreen as String] as? Bool ?? false
        )
    }
}

func panel() -> Window? {
    windows(of: theApp().processIdentifier).first { $0.layer == panelLayer && $0.frame.height > 100 }
}

func openPanel() -> Window {
    guard let panel = panel() else { fail("the panel is closed; run `drive toggle`") }
    return panel
}

/// NSScreen frames are bottom-left based; CGWindow bounds and CGEvent locations are top-left based.
func screen(containing point: CGPoint) -> NSScreen? {
    let mainHeight = NSScreen.screens[0].frame.maxY
    return NSScreen.screens.first { $0.frame.contains(CGPoint(x: point.x, y: mainHeight - point.y - 1)) }
}

func displayIndex(of screen: NSScreen) -> Int {
    var ids = [CGDirectDisplayID](repeating: 0, count: 16)
    var count: UInt32 = 0
    CGGetActiveDisplayList(16, &ids, &count)
    let id = screen.deviceDescription[NSDeviceDescriptionKey("NSScreenNumber")] as! CGDirectDisplayID
    return (ids.prefix(Int(count)).firstIndex(of: id) ?? 0) + 1
}

func axRoot() -> AXUIElement {
    let root = AXUIElementCreateApplication(theApp().processIdentifier)
    // WebKit builds its accessibility tree only for clients that ask for it.
    AXUIElementSetAttributeValue(root, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    return root
}

func attribute(_ element: AXUIElement, _ name: String) -> CFTypeRef? {
    var value: CFTypeRef?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value
}

func string(_ element: AXUIElement, _ name: String) -> String? {
    attribute(element, name) as? String
}

func walk(_ element: AXUIElement, depth: Int = 0, maxDepth: Int = 30, skip: AXUIElement? = nil, _ visit: (AXUIElement, Int) -> Bool) -> AXUIElement? {
    if let skip, CFEqual(element, skip) { return nil }
    if visit(element, depth) { return element }
    guard depth < maxDepth else { return nil }
    for child in attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? [] {
        if let found = walk(child, depth: depth + 1, maxDepth: maxDepth, skip: skip, visit) { return found }
    }
    return nil
}

/// The app's main menu bar also holds the system's Apple menu, so searches leave it out.
func mainMenuBar(_ root: AXUIElement) -> AXUIElement? {
    attribute(root, kAXMenuBarAttribute).map { $0 as! AXUIElement }
}

/// The menu bar icon's menu, told apart from the main menu by its update item.
func statusMenu() -> AXUIElement? {
    let root = axRoot()
    return walk(root, maxDepth: 8, skip: mainMenuBar(root)) { element, _ in
        string(element, kAXRoleAttribute) == "AXMenu"
            && (attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []).contains { string($0, kAXTitleAttribute) == "Check for Updates…" }
    }
}

func labels(_ element: AXUIElement) -> [String] {
    [kAXTitleAttribute, kAXDescriptionAttribute, kAXHelpAttribute].compactMap { string(element, $0) }.filter { !$0.isEmpty }
}

/// The URL of the shown feed. A hidden source's web view is opacity 0 and still in the tree, so take the visible one.
func feedURL() -> String? {
    var urls: [String] = []
    _ = walk(axRoot()) { element, _ in
        if string(element, kAXRoleAttribute) == "AXWebArea", let url = attribute(element, "AXURL") as? URL {
            urls.append(url.absoluteString)
        }
        return false
    }
    guard urls.count > 1 else { return urls.first }
    let hosts = ["instagram": "instagram.com", "tiktok": "tiktok.com", "youtube": "youtube.com"]
    let host = hosts[UserDefaults(suiteName: bundleID)?.string(forKey: "selectedSource") ?? ""] ?? "instagram.com"
    return urls.first { $0.contains(host) } ?? urls.first
}

func post(_ event: CGEvent?) {
    event?.post(tap: .cghidEventTap)
    usleep(20_000)
}

func click(_ point: CGPoint, right: Bool = false) {
    let (down, up, button): (CGEventType, CGEventType, CGMouseButton) = right ? (.rightMouseDown, .rightMouseUp, .right) : (.leftMouseDown, .leftMouseUp, .left)
    post(CGEvent(mouseEventSource: nil, mouseType: .mouseMoved, mouseCursorPosition: point, mouseButton: button))
    post(CGEvent(mouseEventSource: nil, mouseType: down, mouseCursorPosition: point, mouseButton: button))
    post(CGEvent(mouseEventSource: nil, mouseType: up, mouseCursorPosition: point, mouseButton: button))
}

let keyCodes: [String: CGKeyCode] = [
    "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12, "w": 13, "e": 14, "r": 15,
    "y": 16, "t": 17, "o": 31, "u": 32, "i": 34, "p": 35, "l": 37, "j": 38, "k": 40, "n": 45, "m": 46,
    "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23, "9": 25, "7": 26, "8": 28, "0": 29, ",": 43,
    "space": 49, "esc": 53, "up": 126, "down": 125, "left": 123, "right": 124, "tab": 48, "return": 36,
]

func key(_ spec: String) {
    var parts = spec.lowercased().split(separator: "+").map(String.init)
    guard let code = keyCodes[parts.removeLast()] else { fail("unknown key \(spec); known: \(keyCodes.keys.sorted())") }
    var flags: CGEventFlags = []
    for modifier in parts {
        switch modifier {
        case "cmd": flags.insert(.maskCommand)
        case "ctrl": flags.insert(.maskControl)
        case "opt": flags.insert(.maskAlternate)
        case "shift": flags.insert(.maskShift)
        default: fail("unknown modifier \(modifier)")
        }
    }
    for down in [true, false] {
        let event = CGEvent(keyboardEventSource: nil, virtualKey: code, keyDown: down)
        event?.flags = flags
        post(event)
    }
    // The system keeps a posted key's modifiers held, which would turn the next posted click into a ⌃-click.
    guard !flags.isEmpty else { return }
    let release = CGEvent(keyboardEventSource: nil, virtualKey: 0, keyDown: false)
    release?.type = .flagsChanged
    release?.flags = []
    post(release)
}

/// A trackpad flick: a phased scroll, then a momentum tail. Plain wheel events skip the page's gesture handling.
func flick(at point: CGPoint, next: Bool) {
    let source = CGEventSource(stateID: .hidSystemState)
    let sign: Int32 = next ? -1 : 1
    func scroll(_ dy: Int32, phase: Int64, momentum: Int64) {
        let event = CGEvent(scrollWheelEvent2Source: source, units: .pixel, wheelCount: 1, wheel1: dy, wheel2: 0, wheel3: 0)
        event?.location = point
        event?.setIntegerValueField(.scrollWheelEventIsContinuous, value: 1)
        event?.setIntegerValueField(.scrollWheelEventScrollPhase, value: phase)
        event?.setIntegerValueField(.scrollWheelEventMomentumPhase, value: momentum)
        event?.setIntegerValueField(.scrollWheelEventPointDeltaAxis1, value: Int64(dy))
        event?.setDoubleValueField(.scrollWheelEventFixedPtDeltaAxis1, value: Double(dy))
        event?.post(tap: .cghidEventTap)
    }
    CGWarpMouseCursorPosition(point)
    scroll(0, phase: Int64(CGScrollPhase.mayBegin.rawValue), momentum: 0)
    usleep(8_000)
    scroll(2 * sign, phase: Int64(CGScrollPhase.began.rawValue), momentum: 0)
    for velocity: Int32 in [6, 12, 18, 22, 20, 14] {
        usleep(8_000)
        scroll(velocity * sign, phase: Int64(CGScrollPhase.changed.rawValue), momentum: 0)
    }
    usleep(8_000)
    scroll(0, phase: Int64(CGScrollPhase.ended.rawValue), momentum: 0)
    var velocity = 18.0
    scroll(Int32(velocity) * sign, phase: 0, momentum: Int64(CGMomentumScrollPhase.begin.rawValue))
    while velocity > 1 {
        usleep(16_000)
        velocity *= 0.92
        scroll(Int32(velocity.rounded()) * sign, phase: 0, momentum: Int64(CGMomentumScrollPhase.continuous.rawValue))
    }
    usleep(16_000)
    scroll(0, phase: 0, momentum: Int64(CGMomentumScrollPhase.end.rawValue))
}

/// Clicks the button of the shown source, which makes the panel key the way a user's click does and changes nothing.
func focusPanel() {
    _ = openPanel()
    let found = walk(axRoot()) { element, _ in
        string(element, kAXRoleAttribute) == "AXButton" && attribute(element, "AXSelected") as? Bool == true
    }
    guard let button = found, let box = frame(button) else { fail("no selected source button; run `drive ax` to list the controls") }
    click(CGPoint(x: box.midX, y: box.midY))
    usleep(150_000)
}

func press(_ label: String, within scope: AXUIElement? = nil) {
    let wanted = label.lowercased()
    if refusedLabels.contains(where: wanted.contains) { fail("refusing to press \"\(label)\": it changes the user's account, login items or installed app") }
    let roles: Set<String> = ["AXButton", "AXMenuItem", "AXRadioButton", "AXCheckBox", "AXPopUpButton", "AXMenuButton"]
    let root = scope ?? axRoot()
    let found = walk(root, skip: mainMenuBar(root)) { element, _ in
        roles.contains(string(element, kAXRoleAttribute) ?? "") && labels(element).contains { $0.lowercased() == wanted }
    }
    guard let element = found else { fail("no control labelled \"\(label)\"; run `drive ax` to list them") }
    let result = AXUIElementPerformAction(element, kAXPressAction as CFString)
    guard result == .success else { fail("pressing \"\(label)\" failed: \(result.rawValue)") }
}

/// The menu bar icon. Before macOS 26 the app owns its status item window; since then MenuBarAgent hosts it.
func statusItem() -> CGPoint {
    if let item = windows(of: theApp().processIdentifier).first(where: { $0.layer == statusItemLayer }) {
        return CGPoint(x: item.frame.midX, y: item.frame.midY)
    }
    let agent = NSWorkspace.shared.runningApplications.first { $0.localizedName == "MenuBarAgent" }
    let host = agent.flatMap { agent in
        walk(AXUIElementCreateApplication(agent.processIdentifier), maxDepth: 3) { element, _ in
            let children = attribute(element, kAXChildrenAttribute) as? [AXUIElement] ?? []
            return string(element, kAXRoleAttribute) == "AXGroup"
                && children.contains { string($0, kAXRoleAttribute) == "AXApplication" && string($0, kAXTitleAttribute) == "Bum a Reel" }
        }
    }
    var origin = CGPoint.zero, size = CGSize.zero
    guard let host, let position = attribute(host, kAXPositionAttribute), let extent = attribute(host, kAXSizeAttribute),
          AXValueGetValue(position as! AXValue, .cgPoint, &origin), AXValueGetValue(extent as! AXValue, .cgSize, &size) else {
        fail("no menu bar item")
    }
    return CGPoint(x: origin.x + size.width / 2, y: origin.y + size.height / 2)
}

func frame(_ element: AXUIElement) -> CGRect? {
    var origin = CGPoint.zero, size = CGSize.zero
    guard let position = attribute(element, kAXPositionAttribute), let extent = attribute(element, kAXSizeAttribute),
          AXValueGetValue(position as! AXValue, .cgPoint, &origin), AXValueGetValue(extent as! AXValue, .cgSize, &size) else { return nil }
    return CGRect(origin: origin, size: size)
}

/// The shown feed's web area, its frame and the frame of the view it scrolls in.
func shownPage() -> (area: AXUIElement, page: CGRect, view: CGRect) {
    let shown = feedURL()
    var area: AXUIElement?
    _ = walk(axRoot()) { element, _ in
        guard string(element, kAXRoleAttribute) == "AXWebArea", (attribute(element, "AXURL") as? URL)?.absoluteString == shown else { return false }
        area = element
        return true
    }
    guard let area, let page = frame(area), let parent = attribute(area, kAXParentAttribute),
          let view = frame(parent as! AXUIElement) else { fail("no feed page on screen") }
    return (area, page, view)
}

/// How far each action control (like, comment, favorites, share) sits from the view's right edge.
/// A control's box hugs its icon and count, and the column is as wide as its widest control, so the smallest inset is the column's.
func actionInsets() -> [(label: String, inset: Double)] {
    let (area, _, view) = shownPage()
    var insets: [(String, Double)] = []
    _ = walk(area, maxDepth: 60) { element, _ in
        if let label = labels(element).first(where: { ["Like video", "Read or add comments", "Add to Favorites", "Share video"].contains(where: $0.hasPrefix) }),
           ["AXButton", "AXCheckBox"].contains(string(element, kAXRoleAttribute) ?? ""), let box = frame(element), box.width > 1 {
            insets.append((label, Double(view.maxX - box.maxX)))
        }
        return false
    }
    return insets
}

/// The shown feed's page against the view it scrolls in, and each control that reaches past the view's sides.
/// Caption text and links are left out: TikTok fades a long caption out at its own edge.
func edges() -> Bool {
    let (area, page, view) = shownPage()
    print("page \(Int(page.width))x\(Int(page.height)) in view \(Int(view.width))x\(Int(view.height))")
    let controls: Set<String> = ["AXButton", "AXCheckBox", "AXPopUpButton", "AXRadioButton", "AXHeading", "AXTextArea", "AXTextField", "AXSlider", "AXMenuItem"]
    var past = 0
    _ = walk(area, maxDepth: 60) { element, _ in
        let role = string(element, kAXRoleAttribute) ?? ""
        if controls.contains(role), let box = frame(element), box.width > 1, box.maxY > view.minY, box.minY < view.maxY,
           box.minX < view.minX - 1 || box.maxX > view.maxX + 1 {
            past += 1
            print("past the edge: \(role) \"\(labels(element).first ?? "")\" x \(Int(box.minX - view.minX))..\(Int(box.maxX - view.minX))")
        }
        return false
    }
    return page.width <= view.width + 0.5 && past == 0
}

func waitFor(_ seconds: Double, _ done: () -> Bool) -> Bool {
    let deadline = Date().addingTimeInterval(seconds)
    while Date() < deadline {
        if done() { return true }
        usleep(200_000)
    }
    return done()
}

func status() {
    let app = theApp()
    print("pid \(app.processIdentifier) \(app.bundleURL?.path ?? "?")")
    print("accessibility \(AXIsProcessTrusted() ? "trusted" : "NOT TRUSTED") post-events \(CGPreflightPostEventAccess() ? "allowed" : "NOT ALLOWED")")
    print("frontmost \(NSWorkspace.shared.frontmostApplication?.bundleIdentifier ?? "?")")
    for screen in NSScreen.screens {
        let notch = screen.safeAreaInsets.top > 0 ? "notch" : "no notch (pill)"
        print("display -D \(displayIndex(of: screen)) \(screen.localizedName) \(Int(screen.frame.width))x\(Int(screen.frame.height)) \(notch)")
    }
    if let panel = panel() {
        print("panel open window \(panel.id) \(Int(panel.frame.width))x\(Int(panel.frame.height)) at \(Int(panel.frame.minX)),\(Int(panel.frame.minY))")
        print("url \(feedURL() ?? "none")")
    } else {
        print("panel closed")
    }
}

var args = Array(CommandLine.arguments.dropFirst())
guard !args.isEmpty else { fail("usage: drive status|toggle|focus|key|flick|url|press|menu|status-click|click|windows|ax|edges|inset|shot|wait") }
let command = args.removeFirst()
switch command {
case "status":
    status()
case "toggle":
    key("ctrl+opt+r")
case "focus":
    focusPanel()
case "key":
    guard let spec = args.first else { fail("usage: drive key [cmd+|ctrl+|opt+|shift+]<letter, digit, comma, space, esc, up, down, left, right, tab, return>") }
    key(spec)
case "flick":
    let window = openPanel()
    let count = args.count > 1 ? Int(args[1]) ?? 1 : 1
    for _ in 0..<count {
        flick(at: CGPoint(x: window.frame.midX, y: window.frame.midY + 40), next: args.first != "prev")
        usleep(900_000)
    }
case "url":
    if args.first == "--changed-from", args.count > 1 {
        let old = args[1]
        let seconds = args.count > 3 && args[2] == "--timeout" ? Double(args[3]) ?? 8 : 8
        var url: String?
        guard waitFor(seconds, { url = feedURL(); return url != nil && url != old }) else { fail("url still \(old) after \(seconds)s") }
        print(url!)
    } else {
        print(feedURL() ?? "none")
    }
case "press":
    guard let label = args.first else { fail("usage: drive press <label>") }
    press(label)
case "menu":
    guard let title = args.first else { fail("usage: drive menu \"Settings…\"") }
    click(statusItem(), right: true)
    var menu: AXUIElement?
    guard waitFor(3, { menu = statusMenu(); return menu != nil }) else { fail("the menu bar icon's menu did not open") }
    press(title, within: menu)
case "windows":
    for window in windows(of: theApp().processIdentifier, onScreenOnly: false) where window.frame.width > 50 {
        let kind = window.layer == panelLayer ? "panel" : window.title.isEmpty ? "layer \(window.layer)" : "\"\(window.title)\""
        print("\(window.id) \(kind) \(window.onScreen ? "on screen" : "off screen") \(Int(window.frame.width))x\(Int(window.frame.height)) at \(Int(window.frame.minX)),\(Int(window.frame.minY))")
    }
case "status-click":
    click(statusItem())
case "click":
    guard args.count == 2, let x = Double(args[0]), let y = Double(args[1]) else { fail("usage: drive click <x> <y> (top-left global points)") }
    click(CGPoint(x: x, y: y))
case "ax":
    let root = axRoot()
    _ = walk(root, maxDepth: Int(args.first ?? "") ?? 12, skip: mainMenuBar(root)) { element, depth in
        let role = string(element, kAXRoleAttribute) ?? "?"
        let text = labels(element)
        if !text.isEmpty || role == "AXWebArea" || role == "AXWindow" {
            print(String(repeating: "  ", count: min(depth, 20)) + role + " " + text.map { "\"\($0)\"" }.joined(separator: " "))
        }
        return false
    }
case "shot":
    guard let path = args.first else { fail("usage: drive shot <file.png> [--display | --window <id from drive windows>]") }
    let task = Process()
    task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
    if let flag = args.firstIndex(of: "--window"), flag + 1 < args.count {
        task.arguments = ["-x", "-o", "-l", args[flag + 1], path]
    } else if args.contains("--display") {
        let window = openPanel()
        guard let screen = screen(containing: CGPoint(x: window.frame.midX, y: window.frame.minY)) else { fail("no display under the panel") }
        task.arguments = ["-x", "-D", "\(displayIndex(of: screen))", path]
    } else {
        task.arguments = ["-x", "-o", "-l", "\(openPanel().id)", path]
    }
    try task.run()
    task.waitUntilExit()
    guard task.terminationStatus == 0 else { fail("screencapture failed") }
    print(path)
case "inset":
    let (low, high) = (Double(args.first ?? "") ?? 8, Double(args.dropFirst().first ?? "") ?? 14)
    let insets = actionInsets()
    guard !insets.isEmpty else { fail("no action controls on the shown page") }
    for item in insets { print(String(format: "%5.1f  %@", item.inset, item.label)) }
    let edge = insets.map(\.inset).min()!
    print(String(format: "column edge %.1f pt from the right edge", edge))
    guard edge >= low && edge <= high else { fail("the action column is \(edge) pt from the right edge, not within \(Int(low))...\(Int(high))") }
case "edges":
    guard edges() else { fail("the page reaches past the panel") }
case "wait":
    let want = args.first ?? "open"
    let seconds = Double(args.dropFirst().first ?? "") ?? 15
    let ok = waitFor(seconds) {
        switch want {
        case "open": panel() != nil
        case "closed": panel() == nil
        case "feed": feedURL() != nil
        default: fail("usage: drive wait open|closed|feed [seconds]")
        }
    }
    guard ok else { fail("timed out waiting for \(want)") }
    print(want)
default:
    fail("unknown command \(command)")
}
