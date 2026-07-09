---
name: e2e-local-setup
description: E2E ローカル実行に必要なインフラを整備する。run-e2e-local.sh の存在確認・作成、.gitignore への出力ディレクトリ追記、e2e コンテナの起動を行う。
context: fork
allowed-tools: Bash, Read, Write, Edit
---

# E2E ローカルインフラセットアップ

## 手順

### 1. `e2e/run-e2e-local.sh` の確認・作成

ファイルが存在する場合はカラム名（後述）のみ確認して終了する。存在しない場合は以下の要件を満たすスクリプトを作成する。

**必須要件**:
- `exec > >(tee "$RESULT_FILE") 2>&1` で全出力をファイルとターミナルに同時出力する
- `RESULTS_DIR="$(dirname "$0")/e2e-results"` に証跡ファイルを保存する
- 実行前後に `db_snapshot` 関数でDB状態を記録する
- `docker compose --env-file $ENV_FILE --profile e2e exec e2e sh /e2e/run-e2e.sh` でテストを実行する

**DB スナップショットのカラム名**（実スキーマから確定済み。変更禁止）:

| テーブル | 正しいカラム名 | 誤り例（使用禁止） |
|---|---|---|
| `jobs` | `desired_amount` | `desired_price` |
| `applications` | `carrier_tenant_id` | `tenant_id` |

カラム名を変更する場合は `docker exec poc-postgres psql -U app -d logistics_matching --no-psqlrc -c "\d <テーブル名>"` で実スキーマを確認してから行う。

### 2. `.gitignore` の確認・更新

`e2e/e2e-results/` が含まれているかを確認する。含まれていない場合のみ追記する。

```sh
grep -qF 'e2e/e2e-results/' .gitignore || printf '\ne2e/e2e-results/\n' >> .gitignore
```

### 3. コンテナ起動

```sh
MSYS_NO_PATHCONV=1 docker compose --env-file .env.local --profile e2e up -d e2e
```

全コンテナが `running` / `healthy` になるまで待機する（frontend は最大 3 分かかる場合がある）。

```sh
docker compose --env-file .env.local ps
```

### 4. 完了報告

以下を確認して報告する。

- [ ] `e2e/run-e2e-local.sh` が存在し、`exec > >(tee "$RESULT_FILE") 2>&1` を含む
- [ ] `.gitignore` に `e2e/e2e-results/` が含まれている
- [ ] `poc-postgres` / `poc-backend` / `poc-frontend` / `e2e` コンテナがすべて起動中

未達成項目がある場合は原因を報告してセットアップを中断する。
