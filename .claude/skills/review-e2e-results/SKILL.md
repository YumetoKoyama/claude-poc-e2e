---
name: review-e2e-results
description: E2E テスト結果を読み取り、FAIL を区分 A（プロダクトバグ）/ 区分 B（スクリプト問題）/ 区分 C（セキュリティ問題）に分類して BLOCK/SUGGEST/NIT を判定する。
context: fork
allowed-tools: Bash, Read
---

# E2E 結果レビュー（レビュアー）

## 手順

### 1. ログ読み込み

`e2e/e2e-results/` の最新ログを Read する。

### 2. FAIL 分類

各 FAIL を以下の基準で区分する。

**区分 A: プロダクトバグ**（修正対象外）
- テストスクリプトは正しいが、アプリ側（FE/BE）の不具合で失敗している。
- 同じシナリオが UI でも再現する、または既知 FAIL 一覧と一致する。

既知 FAIL（区分 A 確定済み）:
| ID | 根因 |
|---|---|
| E2E-N01 | `onUnauthorized` ハードリダイレクトでエラーバナー消失 |
| E2E-S11 | パスワードリセット後リダイレクトでバナー消失（N01 と同根） |
| E2E-S19 | 運送会社詳細画面で連絡ボタン非表示 |

**区分 B: スクリプト問題**（自動修正対象）
- 日付が過去日になっている（`grep -oE "[0-9]{4}-[0-9]{2}-[0-9]{2}" e2e/run-e2e.sh | sort -u` で確認）
- フィールド名の誤り（`desiredPrice` → `desiredAmount` 等）
- セレクタ・data-testid の不一致
- sleep 不足によるタイミング問題

**区分 C: セキュリティ問題**（優先度別対応）

| テスト ID | 観点 | 期待値 | FAIL 優先度 |
|---|---|---|---|
| SEC-02 / SEC-06 / SEC-07 / SEC-08 / SEC-09 | 認証バイパス / 認可漏れ / JWT 改ざん | 401/403/404 | **Critical（BLOCK）** |
| SEC-04 / SEC-05 | XSS 入力拒否 | 400/422 | **High（BLOCK）** |
| SEC-01 / SEC-03 / SEC-10 | SQLi / 過大入力 | 400/200（500でなければ可） | Medium（SUGGEST） |
| SEC-11 | CSP ヘッダー存在 | EXISTS | Low（NIT） |

### 3. 判定出力

以下の形式で報告する。

```
## レビュー結果
BLOCK=N  SUGGEST=N  NIT=N

### BLOCK（修正必須）
- [区分B] <シナリオ ID>: <原因>（/fix-e2e-scripts で修正可能）
- [区分C-Critical] <SEC-XX>: <観点>

### SUGGEST（推奨修正）
- [区分C-Medium] <SEC-XX>: <観点>

### NIT（任意）
- [区分C-Low] <SEC-11>: CSP ヘッダーなし

### 区分 A（プロダクトバグ・修正対象外）
- <シナリオ ID>: <根因>（別途 Issue 起票推奨）
```

BLOCK == 0 かつ 区分 A のみの場合: **PASS**
BLOCK > 0 かつ 区分 B のみの場合: `/fix-e2e-scripts` で修正して再実行
BLOCK > 0 かつ 区分 C Critical/High が含まれる場合: **ESCALATE**
