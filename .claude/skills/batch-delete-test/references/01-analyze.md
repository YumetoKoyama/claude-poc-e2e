# フェーズ1: ソース・API 分析

## 手順 1: バッチジョブのソース読み込み

`../claude-poc-batch/` 配下を読み、以下を把握する。

- **物理削除対象テーブルと順序**: `PhysicalDeleteItemReader` の SQL を読む
  - 例: `SELECT id FROM %s WHERE is_deleted = TRUE AND deleted_at < NOW() - INTERVAL '1 day'`
  - ステップ定義（`physicalDeleteJob` の step 順）を確認し、外部キー依存の順序（messages → applications → set_applications → jobs）を特定する
- **ジョブ名**: `@Bean` の `Job` 定義から取得する（例: `physicalDeleteJob`）
- **削除条件**: `INTERVAL '1 day'` などの時間条件を確認する（テストでは 2日前に設定して確実に対象化する）

## 手順 2: バックエンド API の確認

`../claude-poc-backend/` と `docs/design/api/` を参照し、STEP-A で使う **作成エンドポイント** と **取得エンドポイント** を特定する。

| 確認項目 | 確認場所 |
|---|---|
| POST エンドポイント（作成） | `docs/design/api/*.yaml` または Controller |
| GET エンドポイント（1件取得） | 同上 |
| 認証方式（Bearer JWT 等） | `docs/design/セキュリティ設計.md` |
| テナント登録 API | `docs/design/api/tenants.yaml` 等 |
| レスポンスの ID フィールド名 | レスポンス DTO または OpenAPI spec |

**重要**: `@SQLRestriction("is_deleted = false")` が Entity に付与されている場合、API の DELETE を実行すると即座に GET が 404 を返すため、バッチの貢献を検証できない。そのため STEP-B は必ず **SQL で直接** soft-delete 状態を設定する。

## 分析結果のまとめ

以下の情報を確定し、フェーズ2・3に引き継ぐ。

- ジョブ名（例: `physicalDeleteJob`）
- 削除対象テーブル一覧と FK 依存順序
- 削除条件の時間閾値（`INTERVAL '1 day'` 等）
- STEP-A で使う POST / GET エンドポイント
- レスポンスの ID フィールド名
- テナント登録エンドポイントと必要なリクエストボディ構造
- 認証方式（Bearer JWT 等）
