# =============================================================
# フロントエンド (Next.js 16 / Node.js 24) Docker ビルド
#
# 前提: claude-poc-frontend/next.config.ts に output: 'standalone' が設定されていること
# ビルドコンテキスト: claude-poc-e2e/docker/
# ソース参照: additional_contexts の frontend_src = ../claude-poc-frontend
# 実行: claude-poc-e2e/ から
#   docker compose up --build
# =============================================================

# Stage 1: Node.js 24 でビルド
FROM node:24-alpine AS builder
WORKDIR /app

# 依存関係のみ先に解決してレイヤーキャッシュを活用する
# --from=frontend_src は docker-compose.yml の additional_contexts で定義
COPY --from=frontend_src package*.json ./
RUN npm ci

# public/ が存在しない場合に備えて空ディレクトリを作成しておく
RUN mkdir -p public

# コンテナ内で npm ci した node_modules を退避する。
# COPY --from=frontend_src . ./ はホスト側の node_modules も含むため、
# そのまま上書きされると @types/* などが欠落して型チェックが失敗する。
RUN mv node_modules /tmp/node_modules_build

# ソースをコピーしてビルド
COPY --from=frontend_src . ./
RUN rm -rf node_modules && mv /tmp/node_modules_build node_modules
RUN npm run build

# Stage 2: Next.js standalone サーバー（最小イメージ）
FROM node:24-alpine AS runner
WORKDIR /app

ENV NODE_ENV=production
ENV HOSTNAME=0.0.0.0
ENV PORT=3000

# standalone 出力をコピー（server.js がエントリポイント）
COPY --from=builder /app/.next/standalone ./
COPY --from=builder /app/.next/static ./.next/static
COPY --from=builder /app/public ./public

EXPOSE 3000
CMD ["node", "server.js"]
