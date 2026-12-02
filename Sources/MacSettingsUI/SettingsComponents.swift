import SwiftUI

// macOS の「システム設定」の見た目に合わせた部品。
// 角丸のカード、区切り線つきの行、灰色の角丸ボタンで構成する。

// MARK: - カード

/// 行をまとめる角丸のカード。中身は `SettingsRow` と `SettingsDivider` を並べる
public struct SettingsCard<Content: View>: View {
    @ViewBuilder var content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        VStack(spacing: 0) { content }
            .background(Color.primary.opacity(0.045), in: RoundedRectangle(cornerRadius: 10))
    }
}

/// カード内の行の区切り線（左に余白を取る）
public struct SettingsDivider: View {
    public init() {}

    public var body: some View {
        Divider().padding(.leading, 14).opacity(0.7)
    }
}

// MARK: - 行

/// 左にタイトルと補足、右に任意の部品（ボタンや値）を置く行
public struct SettingsRow<Trailing: View>: View {
    var icon: String?
    let title: String
    var subtitle: String?
    var truncation: Text.TruncationMode
    @ViewBuilder var trailing: Trailing

    public init(icon: String? = nil, title: String, subtitle: String? = nil,
                truncation: Text.TruncationMode = .tail,
                @ViewBuilder trailing: () -> Trailing) {
        self.icon = icon
        self.title = title
        self.subtitle = subtitle
        self.truncation = truncation
        self.trailing = trailing()
    }

    public var body: some View {
        HStack(spacing: 10) {
            if let icon {
                Image(systemName: icon).foregroundStyle(.secondary)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text(title).lineLimit(1).truncationMode(truncation)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            trailing
        }
        .padding(.horizontal, 14).padding(.vertical, 8)
    }
}

public extension SettingsRow where Trailing == EmptyView {
    init(icon: String? = nil, title: String, subtitle: String? = nil,
         truncation: Text.TruncationMode = .tail) {
        self.init(icon: icon, title: title, subtitle: subtitle, truncation: truncation) { EmptyView() }
    }
}

// MARK: - ボタン

/// 設定アプリの「詳細…」のような、灰色の角丸ボタン
public struct SettingsButtonStyle: ButtonStyle {
    public enum Kind { case normal, destructive }
    var kind: Kind
    public init(kind: Kind = .normal) { self.kind = kind }
    @Environment(\.isEnabled) private var isEnabled

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 12).padding(.vertical, 4)
            .foregroundStyle(kind == .destructive ? Color.white : Color.primary)
            .background(background(pressed: configuration.isPressed), in: RoundedRectangle(cornerRadius: 7))
            .opacity(isEnabled ? 1 : 0.5)
    }

    private func background(pressed: Bool) -> Color {
        switch kind {
        case .normal: Color.primary.opacity(pressed ? 0.16 : 0.09)
        case .destructive: Color.red.opacity(pressed ? 0.75 : 0.9)
        }
    }
}

public extension ButtonStyle where Self == SettingsButtonStyle {
    static var settings: SettingsButtonStyle { SettingsButtonStyle() }
    static var settingsDestructive: SettingsButtonStyle { SettingsButtonStyle(kind: .destructive) }
}

/// アイコンだけの正方形ボタン（ツールバー用）
public struct SettingsIconButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .frame(width: 28, height: 24)
            .background(Color.primary.opacity(configuration.isPressed ? 0.16 : 0.09),
                        in: RoundedRectangle(cornerRadius: 7))
    }
}

public extension ButtonStyle where Self == SettingsIconButtonStyle {
    static var settingsIcon: SettingsIconButtonStyle { SettingsIconButtonStyle() }
}

// MARK: - 検索欄

/// 虫眼鏡と消去ボタンつきの検索欄
public struct SearchField: View {
    let placeholder: String
    @Binding var text: String

    public init(placeholder: String, text: Binding<String>) {
        self.placeholder = placeholder
        self._text = text
    }

    public var body: some View {
        HStack(spacing: 6) {
            Image(systemName: "magnifyingglass").foregroundStyle(.secondary)
            TextField(placeholder, text: $text)
                .textFieldStyle(.plain)
            if !text.isEmpty {
                Button { text = "" } label: {
                    Image(systemName: "xmark.circle.fill").foregroundStyle(.tertiary)
                }
                .buttonStyle(.plain)
                .help("検索を消す")
            }
        }
        .padding(.horizontal, 10).padding(.vertical, 6)
        .background(Color.primary.opacity(0.07), in: RoundedRectangle(cornerRadius: 8))
    }
}

// MARK: - チェック・キー表示

/// 一覧の行の左にある、選択用の丸いチェック
public struct CheckCircle: View {
    let isOn: Bool
    let action: () -> Void

    public init(isOn: Bool, action: @escaping () -> Void) {
        self.isOn = isOn
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                .font(.system(size: 15))
                .foregroundStyle(isOn ? Color.accentColor : Color.secondary.opacity(0.6))
        }
        .buttonStyle(.plain)
        .help(isOn ? "選択を外す" : "選択する")
    }
}

/// 「⏎ 保存」のような、キーと説明の組
public struct KeyHint: View {
    let key: String
    let label: String

    public init(key: String, label: String) {
        self.key = key
        self.label = label
    }

    public var body: some View {
        HStack(spacing: 4) {
            Text(key)
                .padding(.horizontal, 5).padding(.vertical, 1)
                .background(Color.primary.opacity(0.09), in: RoundedRectangle(cornerRadius: 4))
            Text(label)
        }
        .foregroundStyle(.secondary)
    }
}

// MARK: - セクション・トグル行

/// 見出し・カード・注釈をひとまとめにした、設定画面の1区画
public struct SettingsSection<Content: View>: View {
    let title: String?
    let footer: String?
    @ViewBuilder var content: Content

    public init(_ title: String? = nil, footer: String? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.footer = footer
        self.content = content()
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            if let title {
                Text(title).font(.headline).padding(.horizontal, 4)
            }
            SettingsCard { content }
            if let footer {
                Text(footer)
                    .font(.caption).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.horizontal, 4)
            }
        }
    }
}

/// 右端にスイッチを置く行
public struct SettingsToggleRow: View {
    let title: String
    let subtitle: String?
    @Binding var isOn: Bool

    public init(_ title: String, subtitle: String? = nil, isOn: Binding<Bool>) {
        self.title = title
        self.subtitle = subtitle
        self._isOn = isOn
    }

    public var body: some View {
        SettingsRow(title: title, subtitle: subtitle) {
            Toggle("", isOn: $isOn).labelsHidden().toggleStyle(.switch)
        }
    }
}

/// 設定画面の本体。区画を縦に並べてスクロールさせる
public struct SettingsPage<Content: View>: View {
    @ViewBuilder var content: Content

    public init(@ViewBuilder content: () -> Content) { self.content = content() }

    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) { content }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}
