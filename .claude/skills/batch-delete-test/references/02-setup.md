# フェーズ2: Docker インフラの確認

## 手順 3-A: `docker/batch.run.Dockerfile` の確認

```sh
ls docker/batch.run.Dockerfile
```

存在しない場合は処理を中断し、`docker/batch.run.Dockerfile` を作成するよう人間に依頼する。

## 手順 3-B: `docker-compose.yml` の `batch` サービス確認

```sh
grep -q "profiles:.*batch-test" docker-compose.yml && echo "OK" || echo "batch サービスが未定義"
```

存在しない場合は処理を中断し、`profiles: ["batch-test"]` を持つ `batch` サービスを `docker-compose.yml` に追加するよう人間に依頼する。

## 手順 3-C: `.gitignore` への結果ディレクトリ追加

`e2e/batch-test-results/` が含まれていない場合のみ追記する。

```sh
grep -qF 'e2e/batch-test-results/' .gitignore || \
  printf '\ne2e/batch-test-results/\n' >> .gitignore
```

## 完了確認

以下をすべて満たすことを確認してから次フェーズへ進む。

- [ ] `docker/batch.run.Dockerfile` が存在する
- [ ] `docker-compose.yml` に `profiles: ["batch-test"]` を持つ `batch` サービスが存在する
- [ ] `.gitignore` に `e2e/batch-test-results/` が含まれている
