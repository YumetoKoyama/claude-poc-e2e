---
name: e2e-local-run
description: ローカル Docker 環境の E2E テストを「セットアップ → 実行 → レビュー → 修正」ループで整備するオーケストレータ。BLOCK==0 になるか最大 3 回で完了する。
allowed-tools: Bash, Read, Skill
---

# e2e-local-run オーケストレータ

## 役割

`e2e` phase のサブスキルを次の順で呼び出し、BLOCK 件数が 0 になるか max_iterations（3）に到達するまで自動で反復する。

```
1. /e2e-local-setup    — インフラ整備（初回のみ）
2. /run-e2e-local      — テスト実行・ログ保存
3. /review-e2e-results — FAIL 分類・BLOCK/SUGGEST/NIT 判定
4. /fix-e2e-scripts    — 区分 B（スクリプト問題）を修正
   → 2 に戻る（最大 3 回）
```

## 手順

### 1. セットアップ（初回のみ）

Skill ツールで `/e2e-local-setup` を呼ぶ。

### 2. ループ（最大 3 回）

以下を BLOCK == 0 になるまで繰り返す。

1. Skill ツールで `/run-e2e-local` を呼ぶ。
2. Skill ツールで `/review-e2e-results` を呼ぶ。
   - BLOCK が 0 → **PASS** → ループ終了
   - BLOCK が区分 B（スクリプト問題）のみ → `/fix-e2e-scripts` を呼んでから繰り返す
   - BLOCK に区分 C Critical/High（セキュリティ）が含まれる → **ESCALATE** → ループ終了
3. Skill ツールで `/fix-e2e-scripts` を呼ぶ。

### 3. 最終サマリ

終了時に以下を表示する。

```
## E2E ローカル実行サマリ
フェーズ: e2e-local
反復回数: N / 3
結果: PASS / ESCALATE
PASS/FAIL/SKIP: N/N/N
証跡: e2e/e2e-results/<ファイル名>
```

- **PASS**: 「E2E ローカル整備完了。区分 A（プロダクトバグ）が残る場合は別途 Issue 起票してください」
- **ESCALATE**: 「3 回反復後も BLOCK が残っています。未解決一覧を確認して人手対応してください」

## 注意事項

- state は会話コンテキストで管理する（state.json は使用しない）。
- サブスキル呼び出しは **Skill ツール** で行う（Bash で直接実行しない）。
- 区分 A（プロダクトバグ）は修正対象外。FAIL が残っても区分 A のみなら PASS として扱う。
- **compact を実行・提案してはならない。** compact はユーザーが任意のタイミングで手動実行する操作であり、Claude が自律的に行う行為ではない。
