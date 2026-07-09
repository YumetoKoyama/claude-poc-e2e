# ステップ 5: GitHub Project 紐づけ・完了報告

---

## ステップ 5: GitHub Project への紐づけ

作成したすべての Issue を GitHub Project に追加する。

```bash
PROJECT_NUMBER="<コンテキストから取得した PROJECT_NUMBER>"
PROJECT_OWNER="<コンテキストから取得した PROJECT_OWNER>"

# 各 Issue の URL を引数に渡す（Issue ごとに繰り返す）
gh project item-add "$PROJECT_NUMBER" \
  --owner "$PROJECT_OWNER" \
  --url "<ISSUE_URL>"

# API レート制限を避けるため間隔を空ける
sleep 1
```

> **注意:** `gh project item-add` には `project` スコープを持つ PAT が必要。
> `GH_TOKEN` 環境変数に設定された PAT に `project` スコープが付与されていること。

---

## ステップ 6: 完了報告

作成したすべての Issue を以下の形式で報告する。

```markdown
## E2E 失敗 Issue 作成完了

### テスト概要
- 環境: <staging / production>
- 失敗テスト数: <件数>

### 作成した Issue 一覧

| リポジトリ | Issue URL | テスト名 | 判定 | ラベル |
|-----------|----------|---------|------|-------|
| claude-poc-frontend | <URL> | <テスト名> | frontend | type:bug, source:e2e, ... |
| claude-poc-backend  | <URL> | <テスト名> | backend  | type:bug, source:e2e, ... |

### GitHub Project への紐づけ
上記すべての Issue を Project #<番号> に紐づけました。

### 注意が必要な Issue
- `status:needs-discussion` ラベルがついた Issue は原因層が特定できていません。
  frontend・backend 両方に Issue を作成しています。調査後に不要な方をクローズしてください。
- `status:flaky` ラベルがついた Issue は断続的な失敗の可能性があります。
  複数回のテスト実行で再現するか確認してください。
```
