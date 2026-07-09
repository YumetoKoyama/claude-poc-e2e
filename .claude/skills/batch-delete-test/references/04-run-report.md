# フェーズ4: テスト実行・結果報告

## 手順 5: テスト実行

フェーズ3で生成（または確認済みの）スクリプトを即座に実行する。

```sh
cd claude-poc-e2e
MSYS_NO_PATHCONV=1 sh e2e/run-<リソース名>-batch-delete-test.sh
```

`MSYS_NO_PATHCONV=1` は Git Bash on Windows でパス変換を無効化するために必要。

## 手順 6: 結果報告

以下の形式で報告する。

```
| ステップ | 内容 | 結果 |
|---|---|---|
| STEP-A | GET 200（作成直後） | PASS/FAIL |
| STEP-B | SQL soft-delete 設定 | 実行済み |
| STEP-C | SQL COUNT=1（バッチ前） | PASS/FAIL |
| STEP-D | バッチ実行 | PASS/FAIL |
| STEP-E | SQL COUNT=0（バッチ後） | PASS/FAIL |
| STEP-F | GET 404（バッチ後） | PASS/FAIL |

PASS=N  FAIL=N
証跡: e2e/batch-test-results/<ファイル名>
```

FAIL がある場合は `references/known-issues.md` を確認し、原因（ログ・SQL 出力）を合わせて提示する。特定できた場合はその場で修正し、同一シナリオを再実行する。
