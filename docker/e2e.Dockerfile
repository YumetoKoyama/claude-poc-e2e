# =============================================================
# E2E (Playwright / @playwright/cli) Docker ビルド
#
# ビルドコンテキスト: claude-poc-e2e/docker/
# ソース参照: additional_contexts の e2e_src = ./e2e
#
# @playwright/cli はテストランナーではなくエージェント駆動のブラウザ
# ドライバ。コンテナは常駐させ（CMD: sleep infinity）、エージェントが
#   docker compose exec e2e npx playwright-cli <command>
# でブラウザを逐次操作する。
#
# 重要: フロントは NEXT_PUBLIC_API_BASE_URL=http://localhost:8080 を
# ビルド時に埋め込み、バックエンド CORS は ALLOWED_ORIGIN=http://localhost:3000
# 固定。コンテナ内ブラウザの origin/宛先をホストと一致させるため、
# socat で localhost:3000→frontend:3000 / localhost:8080→backend:80 を
# プロキシし、ブラウザは常に http://localhost:3000 を開く（entrypoint 参照）。
# =============================================================

FROM node:24-alpine

# Chromium 本体・描画依存・socat（localhost プロキシ用）
# Chromium は /usr/bin/chromium にインストールされる
# font-noto-cjk: 日本語グリフ。これが無いとスクリーンショット内の
#   日本語（タイトル・ラベル等）が ? や豆腐として描画される
RUN apk add --no-cache \
    chromium \
    nss \
    freetype \
    harfbuzz \
    ca-certificates \
    ttf-freefont \
    font-noto-cjk \
    socat

# npm install 時に playwright が Chromium をダウンロードしようとするのを防ぐ
# （Alpine のシステム Chromium を cli.config.json の executablePath で使用する）
ENV PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1

WORKDIR /e2e

# 依存関係を先に解決してレイヤーキャッシュを活用する
COPY --from=e2e_src package*.json ./
RUN npm install

# シナリオ・設定・entrypoint をコピー（.playwright/cli.config.json を含む）
COPY --from=e2e_src . ./

# localhost プロキシ（IPv4/IPv6）を起動してから常駐する。
# これにより exec で叩く playwright-cli が http://localhost:3000 /
# http://localhost:8080 をそのまま使える。
RUN chmod +x /e2e/docker-entrypoint.sh 2>/dev/null || true
ENTRYPOINT ["/e2e/docker-entrypoint.sh"]
CMD ["sleep", "infinity"]
