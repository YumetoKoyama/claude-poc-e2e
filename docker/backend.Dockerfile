# =============================================================
# バックエンド (Spring Boot 3.5 / Java 25) Docker ビルド
#
# ビルドコンテキスト: claude-poc-e2e/docker/
# ソース参照: additional_contexts の backend_src = ../claude-poc-backend
# 実行: claude-poc-e2e/ から
#   docker compose up --build
# =============================================================

# Stage 1: Maven + Java 25 でビルド
FROM maven:3.9-eclipse-temurin-25 AS build
WORKDIR /app

# 依存関係のみ先に解決してレイヤーキャッシュを活用する
# --from=backend_src は docker-compose.yml の additional_contexts で定義
COPY --from=backend_src pom.xml .
COPY --from=backend_src config ./config
# OpenAPI YAML（設計書の正典）をコンテナ内に配置し generate-sources が参照できるようにする
COPY --from=docs_src docs/design/api ./docs/design/api
RUN mvn -B dependency:go-offline -q -Dopenapi.spec.basedir=/app/docs/design/api

# ソースをコピーしてパッケージング
# -Dmaven.test.skip=true: E2E ビルドでは UT を「コンパイルも実行も」省略し本番 jar だけ生成する。
#   （-DskipTests は実行のみ省略でテストコンパイルは走るため、テストの非互換で本番ビルドが
#     巻き込まれて落ちるのを避ける。E2E ビルドは production jar のみ必要。）
COPY --from=backend_src src ./src
RUN mvn -B clean package -Dmaven.test.skip=true -q -Dopenapi.spec.basedir=/app/docs/design/api

# Stage 2: JRE のみの軽量ランタイム
FROM eclipse-temurin:25-jre-alpine
WORKDIR /app

COPY --from=build /app/target/*.jar app.jar

EXPOSE 80
ENTRYPOINT ["java", "-jar", "app.jar"]
