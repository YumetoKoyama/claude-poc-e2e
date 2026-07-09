# ステップ 4: Issue の作成

---

## 4-1. 既存 Issue の重複確認

Issue を作成する前に、同一テストの失敗 Issue が既に存在しないか確認する。

```bash
# タイトルキーワードで検索（例: テストスイート名）
gh issue list \
  --repo "<オーナー>/<リポジトリ>" \
  --state open \
  --search "[E2E失敗] <テストスイート名>" \
  --json number,title,url
```

既存 Issue が見つかった場合は新規作成せず、既存 Issue にコメントで追記する。

```bash
gh issue comment <Issue番号> \
  --repo "<オーナー>/<リポジトリ>" \
  --body "再発確認: <日時> / 環境: <環境名> / ワークフロー: <URL>"
```

---

## 4-2. frontend / backend Issue の作成

ステップ 2-3 の判定結果に従って、対象リポジトリへ Issue を作成する。

```bash
ISSUE_URL=$(gh issue create \
  --repo "<オーナー>/<リポジトリ>" \
  --title "[E2E失敗] <テストスイート名>: <テスト名の概要>" \
  --body "$(cat <<'EOF'
## 概要
E2E テストの実行中に以下のテストが失敗しました。

- **テスト環境**: <staging / production / local>
- **テストファイル**: `<tests/xxx.spec.ts>`
- **テストスイート**: <スイート名>

## 失敗したテスト

| テスト名 | エラーの概要 |
|---------|------------|
| <テスト名1> | <エラーメッセージの要約> |
| <テスト名2> | <エラーメッセージの要約> |

## エラー詳細

```
<エラーメッセージ・スタックトレースの抜粋>
```

## 原因層の判定
**<frontend / backend>** の問題と推定されます。

判定根拠:
- <判定に至った具体的なエラーシグナル>

## 再現手順
1. <テストファイルパス> を実行する
2. `npx playwright test <テストファイルパス> --headed` で確認できる

## スクリーンショット・トレース
- Playwright レポート（Artifact）: <ワークフロー実行 URL>
  （`playwright-report-<run_id>` Artifact にスクリーンショット・トレースが含まれる）

## 注意事項・未確定事項
<!-- 調査が必要な点や、原因が不明確な点があれば記載 -->
<記載がなければ「なし」と書く>
EOF
)" \
  --label "type:bug,source:e2e,layer:<frontend|backend>,env:<staging|production>,priority:high")
  # --assignee "<GitHubユーザー名>"   # 担当者を設定する場合はコメントを外す
  # --milestone "<マイルストーン名>"  # マイルストーンを設定する場合はコメントを外す
echo "Issue 作成: $ISSUE_URL"
```

---

## 4-3. 原因不明（unclear）な失敗の Issue

原因層が特定できない場合は両リポジトリへ Issue を作成し、`status:needs-discussion` を付与する。

```bash
# frontend リポジトリへ作成
gh issue create \
  --repo "<オーナー>/claude-poc-frontend" \
  --title "[E2E失敗・要調査] <テスト名の概要>" \
  --body "..." \
  --label "type:bug,source:e2e,layer:frontend,status:needs-discussion,priority:medium"
  # --assignee "<GitHubユーザー名>"   # 担当者を設定する場合はコメントを外す
  # --milestone "<マイルストーン名>"  # マイルストーンを設定する場合はコメントを外す

# backend リポジトリへも作成（クロスリンクを本文に記載する）
gh issue create \
  --repo "<オーナー>/claude-poc-backend" \
  --title "[E2E失敗・要調査] <テスト名の概要>" \
  --body "..." \
  --label "type:bug,source:e2e,layer:backend,status:needs-discussion,priority:medium"
  # --assignee "<GitHubユーザー名>"   # 担当者を設定する場合はコメントを外す
  # --milestone "<マイルストーン名>"  # マイルストーンを設定する場合はコメントを外す
```

> **unclear Issue のポイント:**
> - Issue 本文の「注意事項・未確定事項」に「原因層が特定できていないため、frontend・backend 両方に Issue を作成しています」と記載する
> - 各 Issue に相手リポジトリの Issue URL をクロスリンクする

---

## 次のステップ

`.claude/skills/create-issues-from-e2e-failure/references/04-finalize.md` を読み込んでステップ 5 を実行する。
