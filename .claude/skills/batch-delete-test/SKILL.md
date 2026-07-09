---
name: batch-delete-test
description: バッチ物理削除ジョブの疎通テストスクリプトを生成・実行する。「登録→取得確認→バッチ削除→取得不可確認」の6ステップフローを強制する。
context: fork
allowed-tools: Bash, Read, Write, Edit
argument-hint: [バッチジョブ名またはテスト対象リソース]
---

# バッチ物理削除テスト（オーケストレーター）

対象: $ARGUMENTS

## 検証フロー概要

```
[STEP-A] API: リソース作成 → GET 200（バッチ前は取得できる）
[STEP-B] SQL: is_deleted=TRUE / deleted_at=2日前（バッチ対象状態を直接設定）
[STEP-C] SQL: COUNT=1（物理行がまだ存在する）
[STEP-D] docker compose run --rm batch（physicalDeleteJob 実行）
[STEP-E] SQL: COUNT=0（物理行が消えた＝バッチが削除した証明）
[STEP-F] API: GET 404（バッチ後は取得できない）
```

STEP-C と STEP-E の SQL 確認がバッチが削除した証拠になる。このフローを省略・変更してはならない。

## 実行フェーズ

以下の順に実行する。各フェーズは前フェーズの結果を受けて進める。

### フェーズ1: ソース・API 分析

`references/01-analyze.md` の手順に従い、バッチジョブのソースとバックエンド API を読んで
テーブル名・エンドポイント・ID フィールド名を確定する。

### フェーズ2: Docker インフラの確認

`references/02-setup.md` の手順に従い、`docker/batch.run.Dockerfile`・`docker-compose.yml` の
`batch` サービス・`.gitignore` の 3点を確認する。不足があれば人間に依頼して中断する。

### フェーズ3: テストスクリプトの生成

`references/03-generate.md` のテンプレートを使い、フェーズ1の分析結果で
プレースホルダーを置き換えて `e2e/run-<リソース名>-batch-delete-test.sh` を生成する。

### フェーズ4: テスト実行・報告

`references/04-run-report.md` の手順に従い、スクリプトを実行して結果を報告する。
FAIL が発生した場合は `references/known-issues.md` を参照して原因を特定・修正し再実行する。

## 完了条件

- `docker/batch.run.Dockerfile` が存在する
- `docker-compose.yml` に `batch` サービス（`profiles: ["batch-test"]`）が存在する
- `.gitignore` に `e2e/batch-test-results/` が含まれている
- `e2e/run-*-batch-delete-test.sh` が STEP-A〜F と証跡出力を含む
- テスト実行結果が `PASS=6 FAIL=0` で終了している
- `e2e/batch-test-results/` に証跡ログファイルが生成されている
