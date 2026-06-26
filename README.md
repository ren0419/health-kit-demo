# HealthKit Demo

SwiftUI + HealthKit の動作確認デモアプリです。MVVM アーキテクチャを採用し、7種類の健康データをリアルタイムで取得・表示します。

---

## デモ

<details>
<summary>iPhone17</summary>
<p align="center">
  <img width="250" height="500" alt="ScreenRecording_06-26-2026-16-05-17_1" src="https://github.com/user-attachments/assets/c4ac40d7-776c-4e9d-a3a4-475cdfcab98b" />
</p>
</details>

## 概要 / Overview

| 画面 | 内容 |
|------|------|
| ConnectView | 「HealthKitと接続する」ボタンでアクセス許諾を要求 |
| HealthDashboardView | 許諾後に遷移し、取得した健康データを一覧表示 |

---

## セットアップ / Setup

### 必要環境

- **Xcode 26.4 以上**
- **iOS 26.4 以上の実機 iPhone**（HealthKit はシミュレーター非対応）
- Apple Developer アカウント（無料可）

### 手順

1. `HealthKit_Demo.xcodeproj` を Xcode で開く
2. **Signing & Capabilities** でご自身の Apple Developer チームを選択
   - `DEVELOPMENT_TEAM` は既に `9H7UU56ZGA` に設定済み。必要に応じて変更してください
3. iPhone を接続してビルド・実行（⌘R）
4. 「**HealthKitと接続する**」ボタンをタップ → HealthKit 許諾ダイアログが表示される
5. 許諾後、自動でダッシュボード画面に遷移しデータが表示される

> **Note:** 一部データ（心拍数・体重・身長など）はあらかじめヘルスケアアプリに記録がないと「データなし」と表示されます。

---

## アーキテクチャ / Architecture

```
MVVM + Service Layer
┌─────────────────────────────────────────────┐
│  View Layer                                  │
│  ┌───────────────┐  ┌──────────────────────┐ │
│  │  ConnectView  │  │ HealthDashboardView  │ │
│  │               │  │  + MetricRowView     │ │
│  └───────┬───────┘  └──────────┬───────────┘ │
│          │ @Observable          │ @Observable  │
│  ┌───────▼───────┐  ┌──────────▼───────────┐ │
│  │ConnectViewModel│  │HealthDashboardViewModel│
│  └───────┬───────┘  └──────────┬───────────┘ │
│          │                      │              │
│  ┌───────▼──────────────────────▼───────────┐ │
│  │         HealthKitServiceProtocol          │ │
│  │              HealthKitService             │ │
│  └───────────────────┬───────────────────────┘ │
└──────────────────────│─────────────────────────┘
                       │
              ┌────────▼────────┐
              │   HKHealthStore  │
              │  (Apple HealthKit)│
              └──────────────────┘
```

### ファイル構成

```
HealthKit_Demo/
├── HealthKit_DemoApp.swift      # @main エントリー・画面状態管理・DI
├── HealthKit_Demo.entitlements  # HealthKit capability 設定
├── Models/
│   └── HealthMetric.swift       # HealthMetricType enum + HealthMetric struct
├── Services/
│   └── HealthKitService.swift   # HKHealthStore ラッパー・プロトコル定義
├── ViewModels/
│   ├── ConnectViewModel.swift   # 許諾フロー状態管理
│   └── HealthDashboardViewModel.swift  # メトリクス取得・フォーマット
└── Views/
    ├── ConnectView.swift         # 初期画面
    ├── HealthDashboardView.swift # データ一覧画面
    └── HealthMetricRowView.swift # 各メトリクスの行表示
```

---

## 表示する健康データ / Health Metrics

| 項目 | HKIdentifier | クエリ種別 | 集計方法 |
|------|-------------|-----------|---------|
| 歩数 | `stepCount` | HKStatisticsQuery | 当日の合計 (cumulativeSum) |
| 心拍数 | `heartRate` | HKStatisticsQuery | 最新値 (discreteMostRecent) |
| 消費カロリー | `activeEnergyBurned` | HKStatisticsQuery | 当日の合計 (cumulativeSum) |
| 歩行・ランニング距離 | `distanceWalkingRunning` | HKStatisticsQuery | 当日の合計 (cumulativeSum) |
| 体重 | `bodyMass` | HKSampleQuery | 最新1件 |
| 身長 | `height` | HKSampleQuery | 最新1件 |
| 睡眠時間 | `sleepAnalysis` | HKSampleQuery | 昨晩の合計睡眠時間 |

---

## 技術スタック / Tech Stack

| 項目 | 詳細 |
|------|------|
| UI フレームワーク | SwiftUI |
| 状態管理 | `@Observable` (Swift 5.9 Observation) |
| 非同期処理 | Swift Concurrency (async/await, TaskGroup) |
| HealthKit | HKHealthStore, HKStatisticsQuery, HKSampleQuery |
| 最小対応 OS | iOS 26.4 |
| アーキテクチャ | MVVM + Service Layer |

---

## HealthKit 初期化コード / Initialization Code

### 1. HKHealthStore の生成

`HKHealthStore` はアプリ全体で1インスタンスのみ生成し、使い回します。

```swift
import HealthKit

final class HealthKitService {
    private let healthStore = HKHealthStore()
}
```

### 2. 利用可能チェック

HealthKit は iPad や Mac Catalyst では利用できないため、呼び出し前に必ず確認します。

```swift
guard HKHealthStore.isHealthDataAvailable() else {
    // HealthKit 非対応デバイス（iPad など）
    return
}
```

### 3. 読み取りタイプの定義

許諾を要求するデータ型を `Set<HKObjectType>` にまとめます。  
量的データは `HKQuantityType`、カテゴリデータ（睡眠）は `HKCategoryType` を使います。

#### 使用する HKObjectType 一覧

| 識別子 | クラス | 何の数値か | 単位 | 取得範囲 |
|--------|--------|-----------|------|---------|
| `stepCount` | `HKQuantityType` | 歩いた歩数 | 歩 (count) | 当日 0:00〜現在の合計 |
| `heartRate` | `HKQuantityType` | 心拍数（1分あたりの心臓の拍動回数） | bpm (count/min) | 最新の計測値 |
| `activeEnergyBurned` | `HKQuantityType` | 運動や日常動作で消費したアクティブカロリー（基礎代謝は含まない） | kcal | 当日 0:00〜現在の合計 |
| `distanceWalkingRunning` | `HKQuantityType` | 歩行・ランニングで移動した距離 | km | 当日 0:00〜現在の合計 |
| `bodyMass` | `HKQuantityType` | 体重 | kg | 最新の記録値 |
| `height` | `HKQuantityType` | 身長 | cm | 最新の記録値 |
| `sleepAnalysis` | `HKCategoryType` | 睡眠の状態（就寝中 / REM / コア / 深い睡眠 / 覚醒など） | 時間 (h) | 前日 8:00〜当日 12:00 の合計睡眠時間 |

> `HKQuantityType` は数値で記録されるデータ、`HKCategoryType` は定義済みのカテゴリ値（`HKCategoryValueSleepAnalysis` など）で記録されるデータです。

```swift
// 量的データ（数値で表せるもの）
let quantityIdentifiers: [HKQuantityTypeIdentifier] = [
    .stepCount, .heartRate, .activeEnergyBurned,
    .distanceWalkingRunning, .bodyMass, .height
]
var readTypes = Set<HKObjectType>()
for id in quantityIdentifiers {
    if let type = HKObjectType.quantityType(forIdentifier: id) {
        readTypes.insert(type)
    }
}

// カテゴリデータ（睡眠）
if let sleepType = HKObjectType.categoryType(forIdentifier: .sleepAnalysis) {
    readTypes.insert(sleepType)
}
```

### 4. 許諾リクエスト

`requestAuthorization(toShare:read:)` を呼ぶと OS の許諾ダイアログが表示されます。  
このメソッドはユーザーが拒否しても **throw しません**（エラーはデバイス制限など例外的な場合のみ）。

```swift
// 読み取りのみ要求（書き込みなし → toShare は空）
try await healthStore.requestAuthorization(toShare: [], read: readTypes)
```

> **注意:** 許諾ダイアログは初回のみ表示されます。2回目以降は即座に返ります。  
> ユーザーが個別のデータ型を拒否したかどうかは、プライバシー保護のためアプリ側から確認できません。

### 5. データクエリ（コールバック → async/await ブリッジ）

HealthKit のクエリ API はコールバックベースのため、`withCheckedThrowingContinuation` で async/await に変換します。

```swift
// 例: 当日の歩数合計を取得
func fetchStepCount() async throws -> Double? {
    guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return nil }

    let predicate = HKQuery.predicateForSamples(
        withStart: Calendar.current.startOfDay(for: Date()),
        end: Date(),
        options: .strictStartDate
    )

    return try await withCheckedThrowingContinuation { continuation in
        let query = HKStatisticsQuery(
            quantityType: stepType,
            quantitySamplePredicate: predicate,
            options: .cumulativeSum
        ) { _, statistics, error in
            if let error {
                continuation.resume(throwing: error)
                return
            }
            let steps = statistics?.sumQuantity()?.doubleValue(for: .count())
            continuation.resume(returning: steps)
        }
        healthStore.execute(query)  // クエリを登録して実行
    }
}
```

### 6. 複数クエリの並列実行

`withThrowingTaskGroup` を使うと7種類のクエリを並列実行でき、最も遅いクエリの時間で全体が完了します。

```swift
func fetchAllMetrics() async throws -> [String: Double?] {
    try await withThrowingTaskGroup(of: (String, Double?).self) { group in
        group.addTask { ("steps",    try await self.fetchStepCount()) }
        group.addTask { ("heartRate",try await self.fetchHeartRate()) }
        // ... 他のメトリクスを追加

        var results: [String: Double?] = [:]
        for try await (key, value) in group {
            results[key] = value
        }
        return results
    }
}
```

---

## HealthKit 許諾について / HealthKit Authorization

### 読み取りを要求するデータ

アプリは以下のデータの**読み取り**のみを要求します（書き込みは行いません）。

- 歩数 / 心拍数 / 消費カロリー / 歩行・ランニング距離 / 体重 / 身長 / 睡眠分析

### 許諾を拒否した場合

HealthKit の仕様により、ユーザーがどの項目を拒否したかをアプリ側から知ることはできません。拒否された項目は「データなし」と表示されます。

### 後から許諾を変更する

**設定アプリ → プライバシーとセキュリティ → ヘルスケア → HealthKit Demo**

---

## ライセンス / License

MIT License
