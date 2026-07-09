---
name: fix-e2e-scripts
description: review-e2e-results が検出した区分 B（スクリプト問題）を e2e/run-e2e.sh に修正する。過去日・フィールド名誤り・セレクタ不一致・タイミング問題を対象とする。区分 A・C は対象外。
context: fork
allowed-tools: Bash, Read, Edit
---

# E2E スクリプト修正（フィクサー）

## 前提

`/review-e2e-results` が出力した BLOCK 一覧のうち、**区分 B のみ**を修正する。区分 A（プロダクトバグ）と区分 C（セキュリティ）は対象外。

## 手順

### 1. 対象確認

`/review-e2e-results` の BLOCK 一覧から区分 B の項目を抽出する。

### 2. 日付修正

過去日が含まれる場合、今日から最低 7 日以上先の日付に更新する。

```sh
# 現在の日付一覧を確認
grep -oE "[0-9]{4}-[0-9]{2}-[0-9]{2}" e2e/run-e2e.sh | sort -u
```

Edit ツールで `e2e/run-e2e.sh` の該当箇所を修正する。

### 3. フィールド名修正

OpenAPI spec（`docs/design/api/*.yaml`）の `requestBody` と照合し、正しいフィールド名に修正する。

よくある誤り:
- `desiredPrice` → `desiredAmount`
- `fromDate` / `toDate` → `fromDateTime` / `toDateTime`

### 4. セレクタ修正

FE 実装（`claude-poc-frontend/src/`）で `data-testid` を確認し、テストスクリプトのセレクタと突合する。

```sh
grep -rn "data-testid" ../claude-poc-frontend/src/ | grep "<対象要素のキーワード>"
```

### 5. タイミング修正

`sleep` が短すぎる場合は 2 倍程度に延ばす（最大 10 秒）。

### 6. 修正内容の報告

修正した箇所を以下の形式で報告する。

```
## 修正内容
| 項目 | 修正前 | 修正後 |
|---|---|---|
| 日付（XXX シナリオ） | 2024-01-01 | 2026-08-01 |
| フィールド名 | desiredPrice | desiredAmount |
```

修正後、`/run-e2e-local` → `/review-e2e-results` を再度実行するよう orchestrator に制御を返す。
