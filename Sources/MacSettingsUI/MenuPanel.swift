import AppKit
import SwiftUI

// メニューバーのアイコンから出すパネルと、その枠。

/// パネルの枠の形。どのアプリでも同じ丸みにする
public enum PanelStyle {
    /// メニューバーのアイコンの下に出すパネル
    public static let menuRadius: CGFloat = 12
    /// 画面の中央などに浮かべる大きなパネル
    public static let floatingRadius: CGFloat = 16
}

public extension View {
    /// 画面に浮かべるパネルの背景（半透明の角丸と細い縁）
    func floatingPanelBackground() -> some View {
        let shape = RoundedRectangle(cornerRadius: PanelStyle.floatingRadius, style: .continuous)
        return background(.regularMaterial, in: shape)
            .overlay(shape.strokeBorder(Color.primary.opacity(0.12)))
    }
}

/// メニューバーのアイコンの真下に出すパネル。
///
/// `MenuBarExtra` の `.window` は、開いたまま中身の高さが変わると、元の枠の上下中央に中身が浮く。
/// `NSPopover` は上に伸びて画面の外に切れる。そこで位置と大きさを自分で決め、上端をメニューバーの直下に固定する。
/// 前面のアプリは切り替えない。
@MainActor
public final class MenuPanelController: NSObject, NSWindowDelegate {
    public var onClose: (() -> Void)?
    /// ウィンドウの細かい設定（`sharingType` など）を変えるとき、`shouldDropEvent` を使うとき
    public let panel: KeyablePanel
    public var isShown: Bool { panel.isVisible }

    private let hostingView: SizeReportingHostingView<AnyView>
    private let activatesApp: Bool
    /// 開いたときのアイコンの位置と画面。アイコンの幅が変わっても、開いている間は動かさない
    private var anchor: (item: NSRect, visible: NSRect)?
    private var eventMonitor: Any?
    private var lastClosedAt = Date.distantPast

    /// - Parameter activatesApp: 開いたときに自分のアプリを前面に出すか
    public init(activatesApp: Bool = false, content: some View) {
        self.activatesApp = activatesApp
        hostingView = SizeReportingHostingView(rootView: AnyView(
            content
                .background(VisualEffectBackground())
                .clipShape(RoundedRectangle(cornerRadius: PanelStyle.menuRadius, style: .continuous))
        ))
        panel = KeyablePanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                             backing: .buffered, defer: true)
        super.init()
        hostingView.sizingOptions = [.intrinsicContentSize]
        hostingView.onSizeChange = { [weak self] in self?.layout() }
        panel.contentView = hostingView
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.isReleasedWhenClosed = false
        panel.hidesOnDeactivate = false
        panel.becomesKeyOnlyIfNeeded = false
        panel.delegate = self
        panel.onCancel = { [weak self] in self?.close() }
    }

    /// 開いていれば閉じ、閉じていれば開く。開いたら true
    @discardableResult
    public func toggle(from button: NSStatusBarButton) -> Bool {
        if isShown {
            close()
            return false
        }
        // アイコンのクリックでパネルが閉じた直後の同じクリックで、開き直さない
        if Date().timeIntervalSince(lastClosedAt) < 0.25 { return false }
        show(from: button)
        return isShown
    }

    public func show(from button: NSStatusBarButton) {
        guard let window = button.window,
              let visible = (window.screen ?? NSScreen.main)?.visibleFrame else { return }
        anchor = (window.convertToScreen(button.convert(button.bounds, to: nil)), visible)
        layout()
        panel.makeKeyAndOrderFront(nil)
        if activatesApp { NSApp.activate(ignoringOtherApps: true) }
        guard eventMonitor == nil else { return }
        // パネルの外（ほかのアプリ）を押したら閉じる
        eventMonitor = NSEvent.addGlobalMonitorForEvents(
            matching: [.leftMouseDown, .rightMouseDown]
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }
    }

    public func close() {
        guard isShown else { return }
        if let eventMonitor { NSEvent.removeMonitor(eventMonitor) }
        eventMonitor = nil
        // 入力欄の編集を終えてから隠す
        _ = panel.makeFirstResponder(nil)
        panel.orderOut(nil)
        lastClosedAt = Date()
        onClose?()
    }

    public nonisolated func windowDidResignKey(_ notification: Notification) {
        MainActor.assumeIsolated { close() }
    }

    private func layout() {
        guard let anchor else { return }
        panel.setFrame(Self.frame(size: hostingView.fittingSize, item: anchor.item, visible: anchor.visible),
                       display: true)
        panel.invalidateShadow()
    }

    /// 上端をメニューバーの直下に、左端をアイコンの左端にそろえる。左右は画面からはみ出さないようにずらす
    nonisolated static func frame(size: NSSize, item: NSRect, visible: NSRect) -> NSRect {
        let margin: CGFloat = 6
        let height = min(size.height, visible.height - margin)
        let x = max(visible.minX + margin, min(item.minX, visible.maxX - size.width - margin))
        let top = min(item.minY, visible.maxY)
        return NSRect(x: x, y: top - height, width: size.width, height: height)
    }
}

/// 前面のアプリを切り替えずに、キーの入力を受けられるパネル。
/// 枠のないパネルは既定ではキーウィンドウになれないため、文字を打てるようにする
open class KeyablePanel: NSPanel {
    /// esc を押したとき
    public var onCancel: (() -> Void)?
    /// true を返した入力を捨てる
    public var shouldDropEvent: ((NSEvent) -> Bool)?

    open override var canBecomeKey: Bool { true }

    open override func cancelOperation(_ sender: Any?) { onCancel?() }

    open override func sendEvent(_ event: NSEvent) {
        if shouldDropEvent?(event) == true { return }
        super.sendEvent(event)
    }
}

/// 中身の大きさが変わったことを知らせる NSHostingView
final class SizeReportingHostingView<Content: View>: NSHostingView<Content> {
    var onSizeChange: (() -> Void)?

    override func invalidateIntrinsicContentSize() {
        super.invalidateIntrinsicContentSize()
        DispatchQueue.main.async { [weak self] in self?.onSizeChange?() }
    }
}

/// 後ろが透けるパネルの背景
public struct VisualEffectBackground: NSViewRepresentable {
    public init() {}

    public func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = .popover
        view.blendingMode = .behindWindow
        view.state = .active
        return view
    }

    public func updateNSView(_ nsView: NSVisualEffectView, context: Context) {}
}
