import AppKit
import WebKit

// The signed app names one adjacent map. The map may only refer to real
// documents in that tree. No URL handler, network service or shell bridge.
struct Guide {
    let page: URL
    let files: Set<String>

    static let documents = Set("md markdown txt log json yaml yml toml csv tsv pdf png jpg jpeg gif heic webp tiff rtf docx xlsx pptx pages numbers".split(separator: " ").map(String.init))

    static func valid(_ part: String) -> Bool {
        !part.isEmpty && part.utf8.count <= 255 && !part.hasPrefix(".")
        && !part.hasSuffix(" ") && !part.hasSuffix(".")
        && part.rangeOfCharacter(from: CharacterSet(charactersIn: "/\\:").union(.controlCharacters)) == nil
    }

    static func realItem(_ url: URL, folder: Bool) -> Bool {
        guard let values = try? url.resourceValues(forKeys: [.isSymbolicLinkKey, .isAliasFileKey, .isPackageKey, .isRegularFileKey, .isDirectoryKey]),
              values.isSymbolicLink == false, values.isAliasFile != true, values.isPackage != true,
              let attrs = try? FileManager.default.attributesOfItem(atPath: url.path),
              attrs[.type] as? FileAttributeType == (folder ? .typeDirectory : .typeRegular)
        else { return false }
        if folder { return values.isDirectory == true }
        guard let mode = attrs[.posixPermissions] as? NSNumber else { return false }
        return values.isRegularFile == true && mode.intValue & 0o111 == 0
            && FileManager.default.isReadableFile(atPath: url.path)
    }

    init?(_ page: URL) {
        guard page.isFileURL, page.host == nil || page.host == "",
              Self.valid(page.lastPathComponent), page.pathExtension.lowercased() == "html",
              Self.realItem(page, folder: false),
              let text = try? String(contentsOf: page, encoding: .utf8),
              let start = text.range(of: "const MAP_DATA = "),
              let end = text.range(of: ";\n// END MAP_DATA", range: start.upperBound..<text.endIndex) ?? text.range(of: ";\r\n// END MAP_DATA", range: start.upperBound..<text.endIndex),
              let raw = try? JSONSerialization.jsonObject(with: Data(text[start.upperBound..<end.lowerBound].utf8)) as? [String: Any],
              let tree = raw["tree"] as? [[String: Any]], tree.count == 1,
              let children = tree.first?["children"] as? [[String: Any]] else { return nil }
        var paths = Set<String>()
        func collect(_ nodes: [[String: Any]], _ base: String) {
            for node in nodes {
                guard let name = node["name"] as? String, Self.valid(name),
                      node["link"] == nil, node["scanStatus"] == nil else { continue }
                let path = base + name
                if node["type"] as? String == "folder", let nested = node["children"] as? [[String: Any]] {
                    collect(nested, path + "/")
                } else if node["type"] as? String == "file", node["path"] as? String == path {
                    paths.insert(path)
                }
            }
        }
        collect(children, "")
        self.page = page
        files = paths
    }

    func matches(_ url: URL?) -> Bool {
        guard let url, url.isFileURL, url.host == nil || url.host == "",
              url.query == nil, url.fragment == nil, url.user == nil, url.port == nil else { return false }
        return url.standardizedFileURL.path == page.standardizedFileURL.path
    }

    // Accept only the relative URLs created by fileHref. Decode once, component by
    // component. Re-check disk state on every click in case the map is stale.
    func resolve(_ href: String) -> URL? {
        guard href.hasPrefix("./"), !href.contains("?"), !href.contains("#") else { return nil }
        let encoded = href.dropFirst(2).split(separator: "/", omittingEmptySubsequences: false)
        let parts = encoded.compactMap { $0.removingPercentEncoding }
        guard parts.count == encoded.count, !parts.isEmpty, parts.allSatisfy(Self.valid),
              files.contains(parts.joined(separator: "/")) else { return nil }
        var dest = page.deletingLastPathComponent()
        for (index, part) in parts.enumerated() {
            let folder = index != parts.count - 1
            dest = dest.appendingPathComponent(part, isDirectory: folder)
            guard Self.realItem(dest, folder: folder) else { return nil }
        }
        return dest
    }
}

@MainActor
final class Viewer: NSObject, NSApplicationDelegate, WKScriptMessageHandler, WKNavigationDelegate {
    var window: NSWindow!
    var view: WKWebView!
    var guide: Guide?
    private let bridge = """
    window.addEventListener('click', event => {
      const link = event.target.closest?.('a[href]');
      if (!link) return;
      event.preventDefault();
      event.stopImmediatePropagation();
      if (!event.isTrusted || event.button !== 0) return;
      window.webkit.messageHandlers.documentLink.postMessage({
        path: link.getAttribute('href'), reveal: event.altKey
      });
    }, true);
    """

    func applicationDidFinishLaunching(_ notification: Notification) {
        let menu = NSMenu()
        func group(_ label: String) -> NSMenu {
            let item = menu.addItem(withTitle: label, action: nil, keyEquivalent: "")
            let sub = NSMenu(title: label)
            item.submenu = sub
            return sub
        }
        let app = group("导览")
        app.addItem(withTitle: "隐藏导览", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        app.addItem(withTitle: "退出导览", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        let file = group("文件")
        file.addItem(withTitle: "重新载入导览", action: #selector(refresh), keyEquivalent: "r").target = self
        file.addItem(withTitle: "在访达中显示导览", action: #selector(revealMap), keyEquivalent: "f").target = self
        file.items.last?.keyEquivalentModifierMask = [.command, .shift]
        file.addItem(withTitle: "关闭", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        let edit = group("编辑")
        for (name, action, key) in [("撤销","undo:","z"),("剪切","cut:","x"),("复制","copy:","c"),("粘贴","paste:","v"),("全选","selectAll:","a")] {
            edit.addItem(withTitle: name, action: NSSelectorFromString(action), keyEquivalent: key)
        }
        NSApp.mainMenu = menu
        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.preferences.javaScriptCanOpenWindowsAutomatically = false
        let controller = config.userContentController
        controller.add(self, contentWorld: .defaultClient, name: "documentLink")
        controller.addUserScript(WKUserScript(source: bridge, injectionTime: .atDocumentStart, forMainFrameOnly: true, in: .defaultClient))
        view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = self
        let bounds = NSScreen.main?.visibleFrame.size ?? NSSize(width: 1280, height: 860)
        let size = NSSize(width: min(1300, bounds.width - 40), height: min(880, bounds.height - 82))
        window = NSWindow(contentRect: NSRect(origin: .zero, size: size), styleMask: [.titled, .closable, .miniaturizable, .resizable], backing: .buffered, defer: false)
        window.isReleasedWhenClosed = false
        window.contentMinSize = NSSize(width: 460, height: 410)
        window.contentView = view
        window.title = "文件导览"
        window.center()
        window.setFrameAutosaveName("Guide")
        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
        refresh()
    }

    @objc func refresh() {
        let name = Bundle.main.object(forInfoDictionaryKey: "GuidePage") as? String ?? "Workspace.html"
        let root = Bundle.main.bundleURL.deletingLastPathComponent()
        guard Guide.valid(name), let map = Guide(root.appendingPathComponent(name, isDirectory: false)) else {
            guide = nil
            warn("无法读取导览", "请将应用和对应的 HTML 放在同一目录，并确认文件由新版 folder-map 生成。")
            return
        }
        guide = map
        window.title = root.lastPathComponent + "    ·    用默认应用打开文件    ·    ⌥ 点按在访达中显示"
        view.loadFileURL(map.page, allowingReadAccessTo: map.page)
    }

    @objc func revealMap() {
        if let map = guide { NSWorkspace.shared.activateFileViewerSelecting([map.page]) }
    }

    func warn(_ title: String, _ details: String) {
        let alert = NSAlert()
        alert.messageText = title
        alert.informativeText = details
        alert.beginSheetModal(for: window)
    }

    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction,
                 decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        let local = action.targetFrame?.isMainFrame == true && guide?.matches(action.request.url) == true
        decisionHandler(local ? .allow : .cancel)
    }

    func userContentController(_ userContentController: WKUserContentController, didReceive message: WKScriptMessage) {
        guard let map = guide, message.webView === view, message.frameInfo.isMainFrame,
              map.matches(view.url), map.matches(message.frameInfo.request.url),
              let data = message.body as? [String: Any], let path = data["path"] as? String else { return }
        guard let dest = map.resolve(path) else {
            warn("未打开文件", "请检查文件是否已移动。应用不会打开隐藏路径、链接、应用包内的文件或可执行项。结构改变后请更新导览。")
            return
        }
        let workspace = NSWorkspace.shared
        if data["reveal"] as? Bool == true || !Guide.documents.contains(dest.pathExtension.lowercased()) {
            workspace.activateFileViewerSelecting([dest])
        } else if !workspace.open(dest) {
            warn("未找到可用的应用", "按住 ⌥ 点按文件的打开按钮，在访达中选择打开方式。")
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}

@main
struct Main {
    @MainActor static func main() {
        let application = NSApplication.shared
        let delegate = Viewer()
        application.setActivationPolicy(.regular)
        application.delegate = delegate
        withExtendedLifetime(delegate) { application.run() }
    }
}
