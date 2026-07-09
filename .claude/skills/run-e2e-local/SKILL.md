---
name: run-e2e-local
description: e2e/run-e2e-local.sh を実行してテスト結果とログパスを報告する。DB スナップショットとログ保存はスクリプト内で自動実行される。
context: fork
allowed-tools: Bash, Read
---

# E2E テスト実行（プロデューサー）

## 前提

`/e2e-local-setup` が完了していること（run-e2e-local.sh と e2e コンテナが起動済み）。

## 手順

### 1. 実行

```sh
cd claude-poc-e2e
MSYS_NO_PATHCONV=1 sh e2e/run-e2e-local.sh
```

### 2. 結果取得

最新ログファイルのパスを確認する。

```sh
ls -t e2e/e2e-results/ | head -1
```

### 3. 報告

以下を報告する。

- 終了コード（0=全PASS or 区分Aのみ / 1=FAIL あり）
- 証跡ファイルのパス（`e2e/e2e-results/<ファイル名>`）
- サマリ行（`PASS=N FAIL=N SKIP=N`）

サマリ行が見つからない場合はログの末尾 30 行を表示して異常を報告する。
