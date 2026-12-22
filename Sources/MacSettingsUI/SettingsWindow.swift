import AppKit
import SwiftUI

/// 設定画面のウィンドウ。
///
/// メニューバー常駐アプリでは SwiftUI の Settings シーンを開く方法が限られるため、
/// SwiftUI のビューを NSWindow に入れて自分で開く。中身は、最初に開くときに1度だけ作る。
@MainActor
public final class SettingsWindow: NSObject, NSWindowDelegate {
    public var onClose: (() -> Void)?
    private let title: String
    private let size: NSSize
    private let styleMask: NSWindow.StyleMask
    private let content: () -> AnyView
    private var window: NSWindow?

    public init(title: String, size: NSSize,
                styleMask: NSWindow.StyleMask = [.titled, .closable, .resizable],
                @ViewBuilder content: @escaping () -> some View) {
        self.title = title
        self.size = size
        self.styleMask = styleMask
        self.content = { AnyView(content()) }
    }

    public func show() {
        let window = self.window ?? makeWindow()
        self.window = window
        // メニューバーのアプリは前面に出ないため、先に前面に出してから画面を開く
        NSApp.activate(ignoringOtherApps: true)
        window.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let hosting = NSHostingController(rootView: content())
        // ビューの中身に合わせてウィンドウが伸びないよう、最小の大きさだけをビューから受け取る
        hosting.sizingOptions = [.minSize]
        let window = NSWindow(contentViewController: hosting)
        window.title = title
        window.styleMask = styleMask
        window.setContentSize(size)
        window.isReleasedWhenClosed = false
        window.delegate = self
        window.center()
        return window
    }

    public nonisolated func windowWillClose(_ notification: Notification) {
        MainActor.assumeIsolated { onClose?() }
    }
}
