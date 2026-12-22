import SwiftUI

// `SettingsCard` の中に並べる、値の種類ごとの行。

private extension View {
    /// カードの中の行の余白。`SettingsRow` とそろえる
    func settingsRowPadding() -> some View {
        frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 14).padding(.vertical, 8)
    }
}

/// 右に値を文字で出す行
public struct SettingsValueRow: View {
    let title: String
    let value: String

    public init(_ title: String, value: String) {
        self.title = title
        self.value = value
    }

    public var body: some View {
        SettingsRow(title: title) {
            Text(value).monospacedDigit().foregroundStyle(.secondary).multilineTextAlignment(.trailing)
        }
        .accessibilityElement(children: .combine)
    }
}

/// カードの中に文章を出す行。長い文は折り返す
public struct SettingsMessageRow: View {
    let text: String
    let lineLimit: Int?

    public init(_ text: String, lineLimit: Int? = nil) {
        self.text = text
        self.lineLimit = lineLimit
    }

    public var body: some View {
        Text(text)
            .lineLimit(lineLimit)
            .fixedSize(horizontal: false, vertical: true)
            .settingsRowPadding()
    }
}

/// 文字の入力欄の行。下に説明と、入力の誤りを出せる
public struct SettingsTextFieldRow: View {
    let placeholder: String
    @Binding var text: String
    let caption: String?
    let error: String?

    public init(_ placeholder: String, text: Binding<String>, caption: String? = nil, error: String? = nil) {
        self.placeholder = placeholder
        self._text = text
        self.caption = caption
        self.error = error
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(placeholder, text: $text).textFieldStyle(.plain)
            if let caption {
                Text(caption).font(.caption).foregroundStyle(.secondary)
            }
            if let error {
                Text(error).font(.caption).foregroundStyle(.red)
            }
        }
        .settingsRowPadding()
    }
}

/// 値と、増減のボタンを置く行
public struct SettingsStepperRow<Value: Strideable>: View {
    let title: String
    let valueText: String
    @Binding var value: Value
    let range: ClosedRange<Value>
    let step: Value.Stride

    public init(_ title: String, valueText: String, value: Binding<Value>,
                in range: ClosedRange<Value>, step: Value.Stride = 1) {
        self.title = title
        self.valueText = valueText
        self._value = value
        self.range = range
        self.step = step
    }

    public var body: some View {
        SettingsRow(title: title) {
            Text(valueText).foregroundStyle(.secondary).monospacedDigit()
            Stepper(title, value: $value, in: range, step: step).labelsHidden()
        }
    }
}

/// スライダーと値を置く行
public struct SettingsSliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let unit: String
    let step: Double
    let percent: Bool

    /// - Parameter percent: 0〜1 の値を、百分率で見せる
    public init(title: String, value: Binding<Double>, range: ClosedRange<Double>,
                unit: String, step: Double = 1, percent: Bool = false) {
        self.title = title
        self._value = value
        self.range = range
        self.unit = unit
        self.step = percent ? 0.01 : step
        self.percent = percent
    }

    public var body: some View {
        SettingsRow(title: title) {
            HStack(spacing: 8) {
                Slider(value: Binding(get: { value }, set: { value = Self.snap($0, step: step, in: range) }),
                       in: range)
                    .frame(width: 180)
                Text(label)
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 56, alignment: .trailing)
            }
        }
    }

    static func snap(_ value: Double, step: Double, in range: ClosedRange<Double>) -> Double {
        min(max((value / step).rounded() * step, range.lowerBound), range.upperBound)
    }

    private var label: String {
        if percent { return "\(Int((value * 100).rounded()))\(unit)" }
        if step < 1 { return String(format: "%.1f%@", value, unit) }
        return "\(Int(value.rounded()))\(unit)"
    }
}

/// フォルダの場所と、Finderで開く・変更するボタンを置く行
public struct SettingsFolderRow: View {
    let title: String
    @Binding var path: String
    let onOpen: (String) -> Void

    public init(title: String, path: Binding<String>, onOpen: @escaping (String) -> Void) {
        self.title = title
        self._path = path
        self.onOpen = onOpen
    }

    public var body: some View {
        SettingsRow(title: title, subtitle: (path as NSString).abbreviatingWithTildeInPath, truncation: .middle) {
            HStack(spacing: 6) {
                Button("Finderで開く") { onOpen(path) }.buttonStyle(.settings)
                Button("変更…") { choose() }.buttonStyle(.settings)
            }
        }
    }

    private func choose() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.canCreateDirectories = true
        panel.allowsMultipleSelection = false
        panel.directoryURL = URL(fileURLWithPath: path, isDirectory: true)
        panel.prompt = "選択"
        if panel.runModal() == .OK, let url = panel.url { path = url.path }
    }
}

/// ショートカットを表示し、押すと入力待ちになるボタン。キーの受け取りはアプリが行う
public struct ShortcutButton: View {
    let label: String?
    let isRecording: Bool
    let action: () -> Void

    /// - Parameter label: 今のショートカット。なければ nil
    public init(_ label: String?, isRecording: Bool, action: @escaping () -> Void) {
        self.label = label
        self.isRecording = isRecording
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Text(isRecording ? "キーを押す…" : label ?? "未設定")
                .monospacedDigit()
                .foregroundStyle(isRecording ? Color.accentColor : Color.primary)
                .frame(minWidth: 110)
        }
        .buttonStyle(.settings)
        .help(isRecording ? "esc で取り消し" : "クリックして新しいショートカットを押す")
    }
}

/// 下書きを「元に戻す」「保存」する、設定画面の下の帯。左には任意の部品を置く
public struct SettingsSaveBar<Leading: View>: View {
    let canRevert: Bool
    let canSave: Bool
    let onRevert: () -> Void
    let onSave: () -> Void
    @ViewBuilder var leading: Leading

    public init(canRevert: Bool, canSave: Bool, onRevert: @escaping () -> Void,
                onSave: @escaping () -> Void, @ViewBuilder leading: () -> Leading) {
        self.canRevert = canRevert
        self.canSave = canSave
        self.onRevert = onRevert
        self.onSave = onSave
        self.leading = leading()
    }

    public var body: some View {
        VStack(spacing: 0) {
            Divider()
            HStack {
                leading
                Spacer()
                Button("元に戻す", action: onRevert)
                    .buttonStyle(.settings)
                    .disabled(!canRevert)
                Button("保存", action: onSave)
                    .keyboardShortcut(.defaultAction)
                    .disabled(!canSave)
            }
            .padding(12)
        }
    }
}
