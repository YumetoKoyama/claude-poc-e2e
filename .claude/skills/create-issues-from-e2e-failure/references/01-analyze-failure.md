# ステップ 2: テスト失敗内容の解析・原因層の特定

---

## 2-1. テスト結果の読み込み

テスト結果を以下の優先順位で読み込む。

```bash
# ① ファイルが存在する場合は JSON 結果を読む（最も詳細な情報が得られる）
cat playwright-results/results.json 2>/dev/null

# ② ファイルがない場合はログを読む
cat playwright-results/test-log.txt 2>/dev/null

# ③ いずれも存在しない場合はセッション内のテスト出力をそのまま解析する
```

Playwright JSON 結果の主要フィールド:
- `stats.unexpected` - 失敗テスト数
- `suites[].specs[].tests[].results[]` - 各テストの実行結果
  - `status`: `"passed"` / `"failed"` / `"timedOut"` / `"skipped"`
  - `error.message`: エラーメッセージ
  - `error.stack`: スタックトレース
  - `attachments[]`: スクリーンショット・トレースファイル

---

## 2-2. 失敗テストの一覧化

失敗したテストをすべて内部メモに整理する。

各失敗テストについて以下を記録する:
- テストファイルパス（例: `tests/login.spec.ts`）
- テストスイート名・テスト名
- エラーメッセージの要約
- スクリーンショット・トレースの有無

---

## 2-3. 原因層の特定

各失敗テストのエラー内容から、原因が **frontend** / **backend** / **両方（unclear）** かを判定する。

**frontend 判定シグナル（UIの問題）:**
- `expect(locator).toBeVisible()` の失敗（要素が表示されない）
- `expect(locator).toHaveText()` の失敗（テキスト不一致）
- ページナビゲーションの失敗（URL が期待値と異なる）
- スクリーンショット差分による失敗
- CSS / スタイルの assertion 失敗
- `page.waitForSelector()` のタイムアウト（要素が存在しない）

**backend 判定シグナル（API/サーバーの問題）:**
- HTTP ステータスコードのエラー（4xx / 5xx）
- `page.waitForResponse()` でのエラーレスポンス検出
- API レスポンスの JSON 内容が期待値と異なる
- ネットワークリクエストのタイムアウト・接続拒否
- 認証トークン / セッションのエラー

**unclear（両方の可能性あり）:**
- データが画面に表示されない（API が返したかどうか不明）
- ログイン後のリダイレクト失敗
- ページ全体のタイムアウト

**判定結果の整理:**

| テスト名 | エラー概要 | 判定 | 理由 |
|---------|-----------|------|------|
| <テスト名> | <エラー> | frontend / backend / unclear | <判定根拠> |

---

## 2-4. Issue 化の単位を決定する

類似した失敗は 1 Issue にまとめる。以下の基準で Issue 化する:

| まとめ方 | 例 |
|---------|-----|
| 同一テストファイルの失敗は 1 Issue | `tests/login.spec.ts` の複数テスト失敗 → 1 Issue |
| 同一機能の失敗は 1 Issue | 商品一覧に関する複数テスト失敗 → 1 Issue |
| 原因層が異なる場合は別々の Issue | frontend 1 Issue + backend 1 Issue |

---

## 次のステップ

`.claude/skills/create-issues-from-e2e-failure/references/02-labels.md` を読み込んでステップ 3 を実行する。
