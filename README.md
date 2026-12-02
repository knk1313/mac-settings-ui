# MacSettingsUI

macOSの「システム設定」風のSwiftUI部品を集めたSwift Package。角丸のカード、区切り線つきの行、灰色の角丸ボタンで画面を組める。

## 部品

| 部品 | 内容 |
| --- | --- |
| `SettingsPage` | 区画を縦に並べてスクロールさせる画面の本体 |
| `SettingsSection` | 見出し・カード・注釈をまとめた1区画 |
| `SettingsCard` | 行をまとめる角丸のカード |
| `SettingsRow` | 左にタイトルと補足、右に任意の部品を置く行 |
| `SettingsToggleRow` | 右端にスイッチを置く行 |
| `SettingsDivider` | カード内の区切り線 |
| `.settings` / `.settingsDestructive` | 灰色の角丸ボタン、赤い角丸ボタン |
| `.settingsIcon` | アイコンだけの正方形ボタン |
| `SearchField` | 虫眼鏡と消去ボタンつきの検索欄 |
| `CheckCircle` | 一覧の行の左に置く丸いチェック |
| `KeyHint` | 「⏎ 保存」のようなキーと説明の組 |

## 動かすのに必要な環境

- macOS 13以降
- Swift 5.9以降

## 使い方

`Package.swift`に依存を足す。

```swift
dependencies: [
    .package(url: "https://github.com/knk1313/mac-settings-ui", from: "0.1.0")
],
targets: [
    .executableTarget(
        name: "MyApp",
        dependencies: [.product(name: "MacSettingsUI", package: "mac-settings-ui")]
    )
]
```

```swift
import MacSettingsUI

SettingsPage {
    SettingsSection("一般", footer: "起動時に自動で開きます。") {
        SettingsToggleRow("ログイン時に起動", isOn: $launchAtLogin)
        SettingsDivider()
        SettingsRow(title: "保存先", subtitle: "~/Documents") {
            Button("変更…") { }.buttonStyle(.settings)
        }
    }
}
```

## ライセンス

MIT
