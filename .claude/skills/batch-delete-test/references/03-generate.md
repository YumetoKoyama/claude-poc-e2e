# フェーズ3: テストスクリプトの生成

## スクリプトのパス

`e2e/run-<リソース名>-batch-delete-test.sh`

同名ファイルが既に存在し対象リソースが同じ場合はそのまま使用する。

## テンプレート構造

以下の構造に厳密に従う。各ステップは省略禁止。フェーズ1の分析結果（テーブル名・エンドポイント・ID フィールド名）で `<...>` プレースホルダーを置き換える。

```sh
#!/bin/sh
# =============================================================
# <リソース名> バッチ物理削除 → API 疎通テスト（ローカル Docker）
#
# 検証フロー:
#   [STEP-A] リソース作成 → GET 200（バッチ前は取得できる）
#   [STEP-B] SQL: is_deleted=TRUE / deleted_at=2日前（バッチ対象化）
#   [STEP-C] SQL COUNT=1（物理行はまだ存在する）
#   [STEP-D] バッチ実行（<ジョブ名> が物理削除）
#   [STEP-E] SQL COUNT=0（物理行が消えた = バッチが削除した証明）
#   [STEP-F] GET 404（バッチ後は取得できない）
# =============================================================
set -e

ENV_FILE="${ENV_FILE:-.env.local}"
BACK="${BACKEND_URL:-http://localhost:8080}"
PG_CONTAINER="poc-postgres"
PG_USER="${POSTGRES_USER:-app}"
PG_DB="${POSTGRES_DB:-logistics_matching}"
COMPOSE_CMD="docker compose --env-file $ENV_FILE"

TEST_LOGIN="batch_test_<role>_$$"
TEST_PW="Password1234"
PASS=0
FAIL=0

RESULTS_DIR="$(dirname "$0")/batch-test-results"
mkdir -p "$RESULTS_DIR"
RUN_AT=$(date +"%Y%m%d_%H%M%S")
RESULT_FILE="$RESULTS_DIR/${RUN_AT}_<ジョブ名>.log"
exec > >(tee "$RESULT_FILE") 2>&1

echo "実行日時: $(date '+%Y-%m-%d %H:%M:%S')"
echo "スクリプト: run-<リソース名>-batch-delete-test.sh"
echo "対象ジョブ: <ジョブ名>"
echo ""

ok()   { PASS=$((PASS+1)); echo "[PASS] $1"; }
ng()   { FAIL=$((FAIL+1)); echo "[FAIL] $1"; }
info() { echo "[INFO] $1"; }
sep()  { echo ""; echo "--- $1 ---"; }

http_status() {
  curl -s -w "\n%{http_code}" "$@" 2>/dev/null | tail -1
}

psql_exec() {
  docker exec "$PG_CONTAINER" psql -U "$PG_USER" -d "$PG_DB" "$@"
}

# 0. 環境起動
sep "環境起動"
$COMPOSE_CMD up -d postgres backend
elapsed=0
until curl -sf "$BACK/health" >/dev/null 2>&1; do
  sleep 5; elapsed=$((elapsed+5))
  [ $elapsed -ge 120 ] && { echo "[ERROR] backend タイムアウト" >&2; exit 1; }
done
ok "backend 起動確認"

# セットアップ（テナント登録 / ログイン）
sep "セットアップ"
printf '<テナント登録JSONをprintfのhex形式で>' \
  | curl -sf -X POST "$BACK/api/tenants" \
      -H "Content-Type: application/json" --data-binary @- >/dev/null

login_resp=$(curl -sf -X POST "$BACK/api/auth/login" \
  -H "Content-Type: application/json" \
  -d "{\"loginId\":\"$TEST_LOGIN\",\"password\":\"$TEST_PW\"}")
TOKEN=$(echo "$login_resp" | sed 's/.*"accessToken":"\([^"]*\)".*/\1/')
[ -z "$TOKEN" ] || [ "$TOKEN" = "$login_resp" ] && { echo "[ERROR] ログイン失敗" >&2; exit 1; }
info "ログイン完了 (JWT 取得)"

# STEP-A: リソース作成 → GET 200
sep "STEP-A: リソース作成 → GET 200 確認"
create_resp=$(printf '<作成JSONをprintfのhex形式で>' \
  | curl -sf -X POST "$BACK/api/<resource>" \
      -H "Content-Type: application/json" \
      -H "Authorization: Bearer $TOKEN" --data-binary @-)
RESOURCE_ID=$(echo "$create_resp" | sed 's/.*"<idField>":\([0-9]*\).*/\1/')
[ -z "$RESOURCE_ID" ] || [ "$RESOURCE_ID" = "$create_resp" ] && \
  { echo "[ERROR] 作成失敗: $create_resp" >&2; exit 1; }
info "作成完了 (id=$RESOURCE_ID)"

step_a=$(http_status -H "Authorization: Bearer $TOKEN" "$BACK/api/<resource>/$RESOURCE_ID")
[ "$step_a" = "200" ] && ok "STEP-A: GET → 200" \
                       || { ng "STEP-A: GET → 期待 200, 実際 $step_a"; exit 1; }

# STEP-B: SQL でバッチ対象状態に設定
sep "STEP-B: SQL でバッチ対象状態に設定"
psql_exec -c \
  "UPDATE <table> SET is_deleted = TRUE, deleted_at = NOW() - INTERVAL '2 days' WHERE id = $RESOURCE_ID;"
info "SQL 更新完了"

# STEP-C: 物理行がまだ存在する（count=1）
sep "STEP-C: バッチ前 SQL COUNT 確認"
count_before=$(psql_exec -t -c \
  "SELECT COUNT(*) FROM <table> WHERE id = $RESOURCE_ID;" | tr -d ' \n')
[ "$count_before" = "1" ] && ok "STEP-C: COUNT=$count_before（物理行が存在する）" \
                           || { ng "STEP-C: COUNT=$count_before（期待 1）"; exit 1; }

# STEP-D: バッチ実行
sep "STEP-D: バッチ実行（<ジョブ名>）"
$COMPOSE_CMD --profile batch-test run --rm batch
ok "STEP-D: バッチ実行完了"

# STEP-E: 物理行が消えた（count=0）
sep "STEP-E: バッチ後 SQL COUNT 確認"
count_after=$(psql_exec -t -c \
  "SELECT COUNT(*) FROM <table> WHERE id = $RESOURCE_ID;" | tr -d ' \n')
[ "$count_after" = "0" ] && ok "STEP-E: COUNT=$count_after（物理行が削除された）" \
                          || ng "STEP-E: COUNT=$count_after（期待 0 — 物理削除未実施）"

# STEP-F: GET 404
sep "STEP-F: GET 404 確認"
step_f=$(http_status -H "Authorization: Bearer $TOKEN" "$BACK/api/<resource>/$RESOURCE_ID")
[ "$step_f" = "404" ] && ok "STEP-F: GET → 404" \
                        || ng "STEP-F: GET → 期待 404, 実際 $step_f"

echo ""
echo "================================================"
echo "  PASS=$PASS  FAIL=$FAIL"
echo "  証跡: $RESULT_FILE"
echo "================================================"
[ $FAIL -eq 0 ]
```

## 日本語 JSON の扱い（必須）

Git Bash on Windows ではシェル変数に日本語を入れると Shift-JIS で送信され HTTP 500 になる。
必ず `printf '\xNN\xNN...'` で UTF-8 バイト列を直接出力し `--data-binary @-` でパイプする。

```sh
# UTF-8 hex への変換方法（Python で確認）
python3 -c "s='東京'; print(''.join(f'\\\\x{b:02x}' for b in s.encode('utf-8')))"
# → \xe6\x9d\xb1\xe4\xba\xac
```
