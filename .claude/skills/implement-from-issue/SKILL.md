---
name: implement-from-issue
description: 採択済み GitHub Issue をもとに実装・単体テスト・静的解析／lint・E2E テスト・PR 作成・Issue クローズまで一気通貫で自動化するときに使う。機能実装フェーズ向け。
disable-model-invocation: true
argument-hint: <ISSUE-NUMBER>
---

# GitHub Issue から実装・品質チェック・PR 作成を行う

この skill はメインセッションから使う（fork しない）。

対象 Issue: $ARGUMENTS

## 前提条件

- GitHub Issue が起票済みで、実装対象として受け入れられていること
- `gh` CLI がインストール済みで認証が完了していること（`gh auth login` または `GH_TOKEN` 環境変数）
- `git` が利用可能で、リモート `origin` が GitHub に設定済みであること
- 同一内容の Issue であっても対応リポジトリが異なる場合は各リポジトリに個別に Issue を起票する運用であること（横断的な確認が必要なのは設計書のみ）
- 作業ワークスペース内に `claude-poc-docs/` ディレクトリが存在すること

## 手順

### 1. Issue 情報の取得

1. 以下の gh CLI コマンドで Issue 情報を取得する。

```bash
gh issue view $ARGUMENTS --json title,body,labels,assignees,comments
```
2. 以下を展開して内部メモに整理する。
   - タイトル / 本文 / 受け入れ条件 / ラベル / 影響リポジトリ
   - 関連する設計書ファイルパス（本文に記載があれば参照）

### 2. 設計書の確認

- 作業ワークスペース内の `claude-poc-docs/` 配下から関連する設計書を読む。
  - 各リポジトリの Issue はリポジトリごとに独立しているが、設計書は `claude-poc-docs/` で一元管理されている。
  - Issue の影響範囲（画面コンポーネント / API / DB）に対応するファイルを特定する。
- 設計書が存在しない場合はユーザーに確認を取り、作業を中断する。

### 3. ブランチの作成

```bash
git checkout main
git pull --rebase origin main
git checkout -b feature/<機能名>
```

ブランチ名規約: `feature/<機能名>`
- 機能名は英語で記述する
- 基本は 1 単語、最大 3 単語まで
- 複数単語の場合はハイフン（`-`）で繋ぐ
- 例: `feature/user-auth`、`feature/payment`、`feature/order-list-export`

### 4. 実装

メインセッションで直接、設計書に従って実装する。サブエージェントやエージェントチームは使用しない。

- 実装前に既存コードを Glob / Grep で調査し、変更影響範囲を特定する。
- 同じ Entity に触れる場合、backend と db migration を同時並行にしない。
- ファイルの書き込みは `Write` / `Edit` ツールを使用する。

### 4.5. セキュリティチェック（XSS・必須）

実装完了後、PR 作成前に以下を確認する。1つでも未達なら PR 作成に進まない。

**バックエンド:**
```bash
# プレーンテキストDTOに @Pattern が付与されているか
grep -rn "@Pattern" src/main/java/ | grep "\\^\\[\\^<>"
# バリデーション違反で 400 を返すテストが存在するか
grep -rn "400\|BAD_REQUEST" src/test/java/
```
- [ ] プレーンテキストと定義された全 DTO 文字列フィールドに `@Pattern(regexp = "^[^<>]*$")` が付与されているか
- [ ] HTMLタグ含む入力を送信するテストが単体テストに存在し、400 を期待しているか

**フロントエンド:**
```bash
# dangerouslySetInnerHTML にユーザー入力が流れる箇所がないか
grep -rn "dangerouslySetInnerHTML" src/
# CSP ヘッダー設定の確認
grep -rn "Content-Security-Policy\|contentSecurityPolicy" next.config.*
```
- [ ] `dangerouslySetInnerHTML` にユーザー入力データを渡している箇所がゼロか
- [ ] href・src 等 URL 属性にユーザー入力を使う箇所で `javascript:` スキームを排除しているか
- [ ] `next.config.js` に CSP ヘッダーが設定されているか（未設定は PR コメントに記録して続行可）

### 5. コミットと push

コミットメッセージは Conventional Commits 形式を使用する。1 つのコミットに設定できる `type` は必ず 1 種類のみ。

| type | 用途 |
|---|---|
| `feat` | 機能追加 |
| `hotfix` | 緊急修正 |
| `fix` | バグ修正 |
| `docs` | ドキュメント修正 |
| `refact` | 改善するコード修正 |
| `test` | テストコード修正/追加 |
| `chore` | 上記いずれにも当てはまらない場合 |

**type が異なる変更は必ず別コミットに分ける。** 例えば、機能追加とテスト追加は 2 回に分けてコミットする。

```bash
# type ごとに対象ファイルを個別にステージして都度コミットする
git add <typeに対応するファイルを個別に指定>
git commit -m "<type>[optional scope]: <descriptionを日本語で>

<実装内容の日本語サマリ（任意）>

Closes #$ARGUMENTS"

# type が異なる変更がある場合は続けてコミットする（push は最後にまとめて行う）
git add <別typeに対応するファイルを個別に指定>
git commit -m "<別type>[optional scope]: <descriptionを日本語で>

<実装内容の日本語サマリ（任意）>

Closes #$ARGUMENTS"

git push -u origin feature/<機能名>
```

- `description` と `body` は日本語で記載する
- フッターには紐づく Issue 番号を `Closes #<番号>` の形式で記載する
- `main` への直接 push は禁止
- `git add -A` は使わず、変更ファイルを個別に指定する
- push は全コミット完了後に一度だけ行う

### 6. Pull Request 作成

以下の gh CLI コマンドで PR を作成する。

```bash
gh pr create \
  --title "<type>[optional scope]: <descriptionを日本語で>" \
  --body "<下記テンプレートの内容>"
```

```markdown
## 対応 Issue
Closes #$ARGUMENTS

## 概要
<日本語で機能概要を 3〜5 行で記載>

## 実装内容
- <変更点 1>
- <変更点 2>

## 関連リンク
- Issue: #$ARGUMENTS
- 設計書: claude-poc-docs/
```

### 7. 最終報告

以下を Markdown テーブルで報告する。

```
| 項目 | 値 |
| --- | --- |
| Issue | #$ARGUMENTS |
| ブランチ | feature/<機能名> |
| PR URL | https://github.com/<org>/<repo>/pull/<n> |
```

その後、人手レビューが必要であることを明記する。

## 完了条件

- Issue 情報と関連設計書が確認されている
- feature ブランチが作成されている
- 設計書に従って実装が完了している
- PR が作成されている
- 後続の人手レビューが未実施であることが明記されている

## 注意事項

- 大きな変更が発生する場合（ファイル数 > 30 等）は事前にユーザーへ確認する
- 認証情報は環境変数から参照し、リポジトリにコミットしない
