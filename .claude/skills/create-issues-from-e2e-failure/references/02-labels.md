# ステップ 3: ラベルの準備

Issue 作成前に、必要なラベルを各リポジトリに作成する（`--force` で冪等に実行）。
Issue 作成対象のリポジトリ（frontend / backend）ごとに繰り返す。

```bash
REPO="<オーナー>/<リポジトリ名>"

# ---- タイプ系ラベル（type:bug は必須） ----
gh label create "type:bug"                --color "d73a4a" --description "バグ・不具合"                          --repo "$REPO" --force
gh label create "type:regression"         --color "b60205" --description "デグレード・リグレッション"             --repo "$REPO" --force

# ---- 原因層ラベル（E2E 特有） ----
gh label create "layer:frontend"          --color "fbca04" --description "フロントエンド層"                     --repo "$REPO" --force
gh label create "layer:backend"           --color "0052cc" --description "バックエンド・API 層"                 --repo "$REPO" --force

# ---- E2E テスト固有ラベル ----
gh label create "source:e2e"              --color "0e8a16" --description "E2E テストで検出された問題"           --repo "$REPO" --force
gh label create "env:staging"             --color "c5def5" --description "staging 環境で検出"                  --repo "$REPO" --force
gh label create "env:production"          --color "f9d0c4" --description "production 環境で検出"               --repo "$REPO" --force

# ---- 優先度系ラベル ----
gh label create "priority:high"           --color "b60205" --description "優先度: 高（ブロッカーあり）"          --repo "$REPO" --force
gh label create "priority:medium"         --color "e99695" --description "優先度: 中（通常対応）"               --repo "$REPO" --force
gh label create "priority:low"            --color "f9d0c4" --description "優先度: 低（時間があれば）"            --repo "$REPO" --force

# ---- ステータス系ラベル ----
gh label create "status:needs-discussion" --color "cccccc" --description "未確定事項あり・要調査"               --repo "$REPO" --force
gh label create "status:flaky"            --color "e4e669" --description "断続的に失敗するテスト（フレーキー）"   --repo "$REPO" --force
```

> **補足:** `--force` は既存ラベルがあっても上書き作成する。
> 意図しない上書きを防ぎたい場合は `gh label list --repo "$REPO"` で確認してから外すこと。

---

## 次のステップ

`.claude/skills/create-issues-from-e2e-failure/references/03-create-issues.md` を読み込んでステップ 4 を実行する。
