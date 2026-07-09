# =============================================================
# バッチ 実行用イメージ（ローカルテスト向け）
#
# build ステージで jar を生成し、run ステージで即時実行する。
# spring.batch.job.enabled=true で起動と同時にジョブが走る。
#
# @EnableScheduling があるとジョブ完了後もアプリが終了しないため、
# ラッパースクリプトで "status: [COMPLETED]" / "[FAILED]" を検知して
# プロセスを kill し適切な exit code で終了する（最大 120 秒）。
#
# Spring Batch の JobRepository は同一パラメータのジョブを再実行しない。
# そのためラッパースクリプトがタイムスタンプを job parameter として渡し、
# 毎回ユニークな実行として扱わせる。
#
# ビルドコンテキスト: claude-poc-e2e/docker/
# additional_contexts batch_src: ../claude-poc-batch
#
# docker compose --env-file .env.local --profile batch-test \
#   run --rm batch
# =============================================================

FROM maven:3.9-eclipse-temurin-25 AS build

WORKDIR /workspace

COPY --from=batch_src pom.xml .
COPY --from=batch_src config ./config
RUN mvn -B dependency:go-offline -q

COPY --from=batch_src src ./src
RUN mvn -B package -DskipTests -q

# ランタイム
FROM eclipse-temurin:25-jre-alpine

WORKDIR /app
COPY --from=build /workspace/target/*.jar app.jar

# ジョブ完了後に自動終了するラッパースクリプト
# executedAt パラメータをタイムスタンプで渡すことで毎回ユニークな実行にする
RUN printf '#!/bin/sh\n\
LOG=/tmp/batch.log\n\
TIMESTAMP=$(date +%%Y-%%m-%%dT%%H:%%M:%%S)\n\
java -jar /app/app.jar --spring.batch.job.enabled=true "executedAt=$TIMESTAMP" > "$LOG" 2>&1 &\n\
JAVA_PID=$!\n\
i=0\n\
while [ $i -lt 120 ]; do\n\
  if grep -q "status: \\[COMPLETED\\]" "$LOG" 2>/dev/null; then\n\
    kill "$JAVA_PID" 2>/dev/null\n\
    cat "$LOG"\n\
    exit 0\n\
  fi\n\
  if grep -q "status: \\[FAILED\\]" "$LOG" 2>/dev/null; then\n\
    kill "$JAVA_PID" 2>/dev/null\n\
    cat "$LOG"\n\
    exit 1\n\
  fi\n\
  sleep 1\n\
  i=$((i+1))\n\
done\n\
echo "タイムアウト: ジョブが 120 秒以内に完了しませんでした" >&2\n\
kill "$JAVA_PID" 2>/dev/null\n\
cat "$LOG"\n\
exit 1\n\
' > /app/run-job.sh && chmod +x /app/run-job.sh

ENTRYPOINT ["/app/run-job.sh"]
