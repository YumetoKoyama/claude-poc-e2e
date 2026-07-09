# ローカル E2E 実行ガイド

## 概要

このドキュメントでは、ローカル Docker 環境で E2E テストを実行する手順を説明します。

```
 ┌────────────────────────────────────────────────────┐
 │  Docker ネットワーク (app-network)                  │
 │                                                    │
 │  e2e (Playwright / @playwright/cli)                │
 │    ↓  http://frontend:3000 / http://backend (:80)  │
 │  frontend (Next.js)  :3000                         │
 │  backend  (Spring Boot) :80 (host 8080→80)         │
 │  postgres (PostgreSQL 16) :5432                    │
 └────────────────────────────────────────────────────┘
```

- **Playwright** は `e2e` コンテナ内で実行し、Docker ネットワーク上のコンテナ名（`frontend:3000`、`backend`（ポート 80。AWS/ALB と一致））で接続します。
- **DB スキーマ** はバックエンドの Spring Boot (`ddl-auto`) が起動時に自動生成します。SQL ファイルは `claude-poc-backend` リポジトリで管理します。
- **Dockerfile** はすべて `claude-poc-e2e/docker/` に集約しています。各ソースリポジトリには Docker 関連ファイルを置きません。

---

## 前提条件

| ツール | バージョン | 確認コマンド |
|---|---|---|
| Docker Desktop | 4.x 以上 | `docker --version` |
| Docker Compose | v2 以上 | `docker compose version` |

---

## セットアップ（初回のみ）

### 1. 環境変数ファイルを作成する

`claude-poc-e2e/` 直下で以下を実行します。

**Windows (PowerShell)**
```powershell
Copy-Item env.example .env.local
```

**Mac / Linux**
```bash
cp env.example .env.local
```

### 2. 環境変数を設定する

`.env.local` を開いて、以下の必須項目を設定してください。  
**このファイルはコミット・push しないでください。**

| 変数名 | 説明 |
|---|---|
| `POSTGRES_PASSWORD` | PostgreSQL のパスワード（任意の文字列） |
| `JWT_SECRET` | JWT 署名鍵（256 bit 以上のランダム文字列） |

JWT_SECRET の生成例（OpenSSL が使える環境）：
```bash
openssl rand -hex 32
```

---

## Docker サービスの起動

`claude-poc-e2e/` ディレクトリで実行します。

```bash
# 初回 / ソース変更後: ビルドしてから起動（バックグラウンド）
docker compose --env-file .env.local up --build -d

# 2回目以降（変更なし）: そのまま起動
docker compose --env-file .env.local up -d
```

起動完了の確認：

```bash
# 各サービスのステータス確認（State が healthy になるまで待つ）
docker compose ps

# バックエンドのヘルスチェック（ホスト 8080 → コンテナ 80、パスは /health）
curl http://localhost:8080/health
# → {"status":"UP"}
```

> **起動順序**: postgres → backend（ヘルスチェック通過後）→ frontend の順に起動します。  
> backend の起動完了まで最大 2 分程度かかる場合があります。

---

## E2E テストの実行

アプリサービス（postgres・backend・frontend）が起動済みの状態で実行します。

### テスト実行

```bash
# E2E テストをビルドして実行（終了後コンテナを自動削除）
docker compose --env-file .env.local run --rm e2e
```

初回はイメージのビルドが入るため時間がかかります。2 回目以降はキャッシュが効きます。

### テスト結果の確認

テスト終了後、`claude-poc-e2e/e2e/playwright-results/results.json` にホスト側で JSON レポートが出力されます。

```bash
# 結果ファイルの確認
cat e2e/playwright-results/results.json
```

### E2E イメージの再ビルド

テストコードを変更した場合：

```bash
docker compose --env-file .env.local build e2e
docker compose --env-file .env.local run --rm e2e
```

---

## Docker サービスの停止

```bash
# サービスを停止（データは保持）
docker compose --env-file .env.local down

# データ（DB ボリューム）ごと削除してクリーンな状態に戻す
docker compose --env-file .env.local down -v
```

---

## バックエンドのみ再ビルド

ソースを変更してバックエンドだけ再ビルドする場合：

```bash
docker compose --env-file .env.local up --build backend -d
```

---

## トラブルシューティング

### バックエンドが起動しない

```bash
# バックエンドのログを確認
docker compose logs backend
```

- **`POSTGRES_PASSWORD` 関連エラー**: `.env.local` の `POSTGRES_PASSWORD` が設定されているか確認してください。
- **`JWT_SECRET` 関連エラー**: `JWT_SECRET` が 256 bit 以上の長さかどうか確認してください。
- **DB 接続エラー**: `postgres` サービスが正常に起動しているか確認してください（`docker compose ps`）。

### E2E テストが失敗する

```bash
# e2e コンテナのログを確認
docker compose logs e2e

# フロント・バックのヘルスチェック状態を確認
docker compose ps
```

- **接続エラー**: frontend・backend が `healthy` 状態か確認してください。`docker compose run` は `depends_on` の healthcheck を待ちます。
- **Chromium エラー**: `e2e.Dockerfile` で Alpine の `/usr/bin/chromium` をインストールしています。イメージを再ビルドしてください。

### ポートが使用中

```bash
# Windows
netstat -ano | findstr :3000
netstat -ano | findstr :8080
netstat -ano | findstr :5432

# Mac / Linux
lsof -i :3000
lsof -i :8080
lsof -i :5432
```

### Docker ビルドが失敗する

```bash
# キャッシュをクリアして再ビルド
docker compose --env-file .env.local build --no-cache
```

---

## ディレクトリ構成

```
claude-poc-e2e/
├── docker-compose.yml        # サービス定義（postgres / backend / frontend / e2e）
├── env.example               # 環境変数テンプレート（コミット対象）
├── docker/
│   ├── .dockerignore         # ビルドコンテキスト除外設定
│   ├── backend.Dockerfile    # Spring Boot ビルド定義
│   ├── frontend.Dockerfile   # Next.js ビルド定義
│   └── e2e.Dockerfile        # Playwright (@playwright/cli) ビルド定義
├── e2e/
│   ├── package.json          # @playwright/cli@^0.1.13
│   ├── .playwright/
│   │   └── cli.config.json   # Chromium 起動設定（executablePath + --no-sandbox）
│   ├── playwright-results/   # テスト結果 JSON（gitignore 対象）
│   └── tests/
│       └── health.spec.ts    # 疎通確認テスト（E2E-001 / E2E-002）
└── docs/
    └── local-setup.md        # このファイル
```

関連リポジトリ（ビルド時に参照）：

| リポジトリ | 用途 |
|---|---|
| `claude-poc-frontend` | Next.js フロントエンドのソース |
| `claude-poc-backend` | Spring Boot バックエンドのソース・SQL ファイル |
