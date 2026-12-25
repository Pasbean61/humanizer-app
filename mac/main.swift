import Cocoa
import WebKit
import Security

enum Keychain {
    static let service = "Humanizer 人话 – Anthropic API Key"
    static let account = "anthropic"
    static func get(_ acct: String = account) -> String? {
        let q: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service,
                                kSecAttrAccount as String: acct, kSecReturnData as String: true, kSecMatchLimit as String: kSecMatchLimitOne]
        var out: CFTypeRef?
        guard SecItemCopyMatching(q as CFDictionary, &out) == errSecSuccess, let d = out as? Data else { return nil }
        return String(data: d, encoding: .utf8)
    }
    @discardableResult static func set(_ value: String, _ acct: String = account) -> Bool {
        let base: [String: Any] = [kSecClass as String: kSecClassGenericPassword, kSecAttrService as String: service, kSecAttrAccount as String: acct]
        SecItemDelete(base as CFDictionary)
        if value.isEmpty { return true }
        var add = base; add[kSecValueData as String] = Data(value.utf8)
        return SecItemAdd(add as CFDictionary, nil) == errSecSuccess
    }
}

final class Bridge: NSObject, WKScriptMessageHandlerWithReply {
    func userContentController(_ uc: WKUserContentController, didReceive message: WKScriptMessage,
                               replyHandler: @escaping (Any?, String?) -> Void) {
        guard let d = message.body as? [String: Any], let cmd = d["cmd"] as? String else { replyHandler(nil, "bad message"); return }
        switch cmd {
        case "get": replyHandler(Keychain.get() ?? "", nil)
        case "set": replyHandler(Keychain.set(d["value"] as? String ?? ""), nil)
        case "copy":
            NSPasteboard.general.clearContents()
            NSPasteboard.general.setString(d["text"] as? String ?? "", forType: .string)
            replyHandler(true, nil)
        default: replyHandler(nil, "unknown command")
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate, WKUIDelegate {
    var window: NSWindow!
    var web: WKWebView!
    let selftest = CommandLine.arguments.contains("--selftest")

    func applicationDidFinishLaunching(_ n: Notification) {
        buildMenu()
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.addScriptMessageHandler(Bridge(), contentWorld: .page, name: "hz")
        cfg.preferences.setValue(true, forKey: "developerExtrasEnabled")
        web = WKWebView(frame: .zero, configuration: cfg)
        web.navigationDelegate = self
        web.uiDelegate = self
        web.setValue(false, forKey: "drawsBackground")
        web.autoresizingMask = [.width, .height]

        let fx = NSVisualEffectView()
        fx.material = .underWindowBackground
        fx.blendingMode = .behindWindow
        fx.state = .followsWindowActiveState
        fx.autoresizingMask = [.width, .height]

        window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 1280, height: 840),
                          styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.title = "Humanizer 人话"
        window.minSize = NSSize(width: 760, height: 560)
        window.setFrameAutosaveName("HumanizerMain")
        window.contentView = fx
        fx.frame = window.contentView!.bounds
        web.frame = fx.bounds
        fx.addSubview(web)
        if window.frame.origin == .zero { window.center() }
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        let res = Bundle.main.resourceURL!
        web.loadFileURL(res.appendingPathComponent("web/index.html"), allowingReadAccessTo: res.appendingPathComponent("web"))
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ s: NSApplication) -> Bool { true }

    // open external links in the default browser
    func webView(_ w: WKWebView, decidePolicyFor a: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        if let u = a.request.url, u.scheme != "file", u.scheme != "about" {
            if u.scheme == "https" { NSWorkspace.shared.open(u) }
            decisionHandler(.cancel); return
        }
        decisionHandler(.allow)
    }
    func webView(_ w: WKWebView, createWebViewWith c: WKWebViewConfiguration, for a: WKNavigationAction, windowFeatures f: WKWindowFeatures) -> WKWebView? {
        if let u = a.request.url, u.scheme == "https" { NSWorkspace.shared.open(u) }
        return nil
    }

    // `Humanizer --selftest` checks the page, the API connection and the Keychain, prints one line and quits
    func webView(_ w: WKWebView, didFinish nav: WKNavigation!) {
        guard selftest else { return }
        let js = """
        const out = {};
        out.prev = localStorage.getItem('hz.selftest');
        localStorage.setItem('hz.selftest', String(Date.now()));
        out.bridge = !!window.webkit?.messageHandlers?.hz;
        out.vib = document.documentElement.classList.contains('vib');
        out.skills = document.querySelectorAll('.card').length;
        out.title = document.title;
        try { const r = await fetch('https://api.anthropic.com/v1/models', {headers: {'x-api-key': 'sk-ant-selftest-invalid', 'anthropic-version': '2023-06-01', 'anthropic-dangerous-direct-browser-access': 'true'}});
              out.api = r.status; out.apiBody = (await r.json())?.error?.type; } catch (e) { out.api = 'ERR ' + e; }
        return JSON.stringify(out);
        """
        web.callAsyncJavaScript(js, arguments: [:], in: nil, in: .page) { r in
            var line = ""
            switch r { case .success(let v): line = "\(v)"; case .failure(let e): line = "JSERR \(e)" }
            let kc = Keychain.set("selftest-value", "selftest") && Keychain.get("selftest") == "selftest-value"
            Keychain.set("", "selftest")
            print("SELFTEST \(line) keychain=\(kc)")
            fflush(stdout)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { NSApp.terminate(nil) }
        }
    }

    @objc func runJS(_ sender: NSMenuItem) { web.evaluateJavaScript(sender.representedObject as! String) }

    func buildMenu() {
        let main = NSMenu()
        func sub(_ title: String, _ items: [NSMenuItem]) { let m = NSMenu(title: title); items.forEach(m.addItem); let it = NSMenuItem(); it.submenu = m; main.addItem(it) }
        func item(_ t: String, _ a: Selector?, _ k: String = "", _ mods: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let i = NSMenuItem(title: t, action: a, keyEquivalent: k); i.keyEquivalentModifierMask = mods; return i }
        func js(_ t: String, _ code: String, _ k: String = "", _ mods: NSEvent.ModifierFlags = .command) -> NSMenuItem {
            let i = item(t, #selector(runJS(_:)), k, mods); i.target = self; i.representedObject = code; return i }
        let name = "Humanizer 人话"
        sub(name, [item("关于 \(name)", #selector(NSApplication.orderFrontStandardAboutPanel(_:))), .separator(),
                   js("设置…", "hz.settings()", ","), .separator(),
                   item("隐藏 \(name)", #selector(NSApplication.hide(_:)), "h"),
                   item("隐藏其他", #selector(NSApplication.hideOtherApplications(_:)), "h", [.command, .option]),
                   item("全部显示", #selector(NSApplication.unhideAllApplications(_:))), .separator(),
                   item("退出 \(name)", #selector(NSApplication.terminate(_:)), "q")])
        sub("编辑", [item("撤销", Selector(("undo:")), "z"), item("重做", Selector(("redo:")), "z", [.command, .shift]), .separator(),
                    item("剪切", #selector(NSText.cut(_:)), "x"), item("拷贝", #selector(NSText.copy(_:)), "c"),
                    item("粘贴", #selector(NSText.paste(_:)), "v"), item("全选", #selector(NSText.selectAll(_:)), "a")])
        sub("改写", [js("开始改写", "hz.start(false)", "\r"), js("多技能对比", "hz.start(true)", "\r", [.command, .shift]),
                    js("停止", "hz.stop()", "."), .separator(), js("历史与技能原文", "hz.hist()", "y")])
        let win = [item("最小化", #selector(NSWindow.performMiniaturize(_:)), "m"), item("缩放", #selector(NSWindow.performZoom(_:))),
                   item("关闭窗口", #selector(NSWindow.performClose(_:)), "w")]
        sub("窗口", win)
        NSApp.mainMenu = main
        NSApp.windowsMenu = main.items.last?.submenu
    }
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.setActivationPolicy(.regular)
app.run()
