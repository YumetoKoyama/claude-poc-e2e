---
name: create-issues-from-e2e-failure
description: Claude Codeが@playwright/cliで実行したE2Eテストが失敗した場合に呼び出す。失敗内容を解析してフロントエンド・バックエンドのリポジトリへIssueを作成し、GitHub Projectへの紐づけとラベル付与を行う。
disable-model-invocation: true
---

# E2E テスト失敗時に Issue を作成する

このスキルは `@playwright/cli` でテストを実行した後、失敗が検出された場合に呼び出す。
テストがすべて成功した場合はこのスキルを呼び出さない。

## 前提条件

- `gh` CLI が認証済みであること（`GH_TOKEN` 環境変数に PAT が設定済み）
- PAT のスコープ: `repo`・`project`・`read:org`
- Issue 作成先の各リポジトリが存在していること
- 連携先の GitHub Project が存在していること

---

## 実行手順（概要）

| ステップ | 内容 | 参照ファイル |
|---------|------|------------|
| 1 | 実行コンテキストの確認 | 本ファイル参照 |
| 2 | テスト失敗内容の解析・原因層の特定 | `references/01-analyze-failure.md` |
| 3 | ラベルの準備 | `references/02-labels.md` |
| 4 | Issue の作成 | `references/03-create-issues.md` |
| 5 | Project 紐づけ・完了報告 | `references/04-finalize.md` |

---

## ステップ 1: 実行コンテキストの確認

以下の情報を現在のセッション・プロンプトから読み取り、内部メモに整理する。

- テスト対象環境（staging / production / local）
- Issue 作成先オーナー（org 名またはユーザー名）
- GitHub Project 番号・オーナー
- テスト結果ファイルのパス（`playwright-results/results.json` が標準）

確認後、`.claude/skills/create-issues-from-e2e-failure/references/01-analyze-failure.md` を読み込んでステップ 2 を実行する。

---

## 完了条件

- すべての失敗テストが解析されている
- 原因層（frontend / backend / 両方）ごとに適切なリポジトリへ Issue が作成されている
- すべての Issue に適切なラベルが設定されている
- すべての Issue が GitHub Project に紐づけられている
- 原因不明な失敗は `status:needs-discussion` ラベルを付与している

## 注意事項

- 同一テストが複数回連続して失敗している場合は、既存 Issue に追記するのではなく
  重複 Issue を避けるため `gh issue list` で既存 Issue を確認してから作成すること
- フレーキーな失敗（断続的な失敗）と恒常的な失敗を区別できる場合は、
  Issue 本文にその旨を記載すること
