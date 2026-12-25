import AppKit
import ServiceManagement

// Query the system each time the menu opens. A change in System Settings must
// take precedence even if the app has stayed open since the last login.
protocol LoginService {
    var status: SMAppService.Status { get }
    func register() throws
    func unregister() throws
}

extension SMAppService: LoginService {}

final class LoginItem: NSObject {
    let item = NSMenuItem(title: "开机自启动", action: #selector(choose), keyEquivalent: "")
    private let service: LoginService

    init(service: LoginService = SMAppService.mainApp) {
        self.service = service
        super.init()
        item.target = self
        item.toolTip = "登录这台 Mac 时自动打开 snowMeezer"
    }

    func refresh() {
        let status = service.status
        item.state = status == .enabled ? .on : .off
        item.title = status == .requiresApproval ? "开机自启动（待允许）…" : "开机自启动"
    }

    @objc private func choose() {
        defer { refresh() }
        let status = service.status
        do {
            if status == .requiresApproval {
                let alert = NSAlert()
                alert.messageText = "开机自启动尚未获得允许"
                alert.informativeText = "请在系统设置的「登录项」中允许 snowMeezer，或移除这条登录项。"
                alert.addButton(withTitle: "打开登录项")
                alert.addButton(withTitle: "取消")
                alert.addButton(withTitle: "移除登录项")
                switch alert.runModal() {
                case .alertFirstButtonReturn: SMAppService.openSystemSettingsLoginItems()
                case .alertThirdButtonReturn: try service.unregister()
                default: break
                }
            } else if status == .enabled {
                try service.unregister()
            } else {
                try service.register()
                if service.status == .requiresApproval { SMAppService.openSystemSettingsLoginItems() }
            }
        } catch {
            let alert = NSAlert()
            alert.messageText = "未能更改开机自启动"
            alert.informativeText = "请确认应用已放在固定位置，再检查系统设置中的「登录项」。\n\n" + error.localizedDescription
            alert.addButton(withTitle: "打开登录项")
            alert.addButton(withTitle: "取消")
            if alert.runModal() == .alertFirstButtonReturn { SMAppService.openSystemSettingsLoginItems() }
        }
    }
}

#if DIAGNOSTICS
extension LoginItem {
    static func checkMenu() {
        // Exercise the actual menu action without modifying the tester's login items.
        final class Stub: LoginService {
            var status = SMAppService.Status.notRegistered
            var changes = 0
            func register() throws { status = .enabled; changes += 1 }
            func unregister() throws { status = .notRegistered; changes += 1 }
        }
        let stub = Stub()
        let login = LoginItem(service: stub)
        let menu = NSMenu()
        menu.addItem(login.item)
        login.refresh()
        precondition(login.item.title == "开机自启动" && login.item.state == .off && stub.changes == 0)
        menu.performActionForItem(at: 0)
        precondition(login.item.state == .on && stub.changes == 1)
        menu.performActionForItem(at: 0)
        precondition(login.item.state == .off && stub.changes == 2)
        stub.status = .requiresApproval
        login.refresh()
        precondition(login.item.state == .off && login.item.title.contains("待允许"))
        stub.status = .enabled
        login.refresh()
        precondition(login.item.state == .on && stub.changes == 2)
        stub.status = .notFound
        login.refresh()
        precondition(login.item.state == .off && stub.changes == 2)
        print("PASS login menu: opt-in, toggle, pending, external changes, missing service")
    }
}
#endif
