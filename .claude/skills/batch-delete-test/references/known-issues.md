# 既知の落とし穴と対処法

| 問題 | 原因 | 対処 |
|---|---|---|
| HTTP 500 `Invalid UTF-8 start byte` | シェル変数内の日本語が Shift-JIS で送信された | `printf '\xNN'` hex + `--data-binary @-` に変更 |
| `curl exit 23` | `-o /dev/null` が Windows Git Bash で失敗 | `curl -s -w "\n%{http_code}" \| tail -1` を使う |
| `curl exit 26` | `mktemp` で作ったファイルパスが Windows で変換される | ファイルを使わずパイプで渡す |
| バッチが2回目以降にすべてのステップをスキップ | Spring Batch の JobRepository が同一パラメータをスキップ | `docker/batch.run.Dockerfile` の `run-job.sh` が `executedAt=$TIMESTAMP` を渡すことで解消（既存 Dockerfile で対処済み） |
| `docker compose run --rm batch` がハングする | `@EnableScheduling` でジョブ後もアプリが終了しない | `docker/batch.run.Dockerfile` の `run-job.sh` が `status: [COMPLETED]` を検知して kill（既存 Dockerfile で対処済み） |
| GET が STEP-B 後すでに 404 を返す | `@SQLRestriction("is_deleted = false")` が Entity に付いている | STEP-B では API DELETE を使わず SQL で直接設定する（このスキルの設計通り） |
