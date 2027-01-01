# For Developer Memo

## Directory Structure

- src/: 純粋なロジック
- web/app/: Misoで書いたコード
- web/static/dial.css: 残り時間の計器の見た目(タブと小窓で共有)
- web/static/pip.js: misoが用意していないブラウザの機能を使うためのリソース

2種類のcabalの使い分けは以下

| | `myapp.cabal`（ルート） | `web/pomodoro.cabal` |
| -------------- | ---------------------------------------------- | ------------------------------------------ |
| 対象 | `src/Timer.hs`（ロジック）と `test/Spec.hs` | `web/app/`（画面）と `src/Timer.hs` |
| コンパイラ | 通常のGHC | GHCのJavaScriptバックエンド |
| 依存の取得元 | nixpkgsのみ | misoはgit、他はHackage |

## Initial Set Up

```shell
nix develop
# direnvを使う場合
direnv allow
```

> [!NOTE]
> devShellに含まれるtricorderはhaskell.nixでビルドされるため、キャッシュ(`cache.iog.io` / `tweag-tricorder.cachix.org`)が使えないとGHCからのソースビルドになる。
> 初回の`nix develop`で`flake.nix`の`nixConfig`を受け入れるか、`nix.conf`に`extra-substituters` / `extra-trusted-public-keys`を追加しておく。

## build web

GHC JSバックエンドの環境はflakeとは別に`web/shell.nix`で用意している。

```shell
cd web
nix-shell --run "cabal update"   # 初回のみ。GHC JSクロスコンパイラのビルドに時間がかかる
nix-shell --run 'make build && make serve'
```

```shell
# one linerバージョン
cd web && nix-shell --run 'make build && make serve' && cd ../
```

> [!TIP]
> `http://127.0.0.1:8000/?seconds=60`のように`?seconds=`を付けると、指定した秒数で終わるので動作確認しやすい。

> [!NOTE]
> PiPと通知はlocalhostかHTTPSでしか動かないため、`file://`で開かず`make serve`を使う。

## run test

`src/Timer.hs`はブラウザに依存しないので、ネイティブのGHCでテストできる。

```shell
runghc -isrc test/Spec.hs
# nix上でビルドしてtest-suiteを実行する(CIと同じ)
nix flake check
```

## Liquid Haskell

```shell
# これだけを実行する(Linuxではx86_64-linuxなどに読み替える)
nix build -L --no-link .#checks.aarch64-darwin.liquidhaskell
```

## formatter

- treefmt
  - ormolu
  - hlint(lintのみ。指摘があると失敗する)
  - nixfmt
  - mdformat
  - ghalint
  - pinact

> [!NOTE]
> pinactはGitHub APIを使うため、ネットワークの無い`nix flake check`ではpinactを除外している。

```shell
nix fmt
# ビルド・テスト・整形漏れ・hlint・cabal checkのチェック(CIでも実行)
nix flake check
```

## tricorder

```shell
tricorder ui
# 非対話で確認する場合
tricorder start
tricorder status
tricorder test suites
```

> [!NOTE]
> `.ghci`(ユーザーの`~/.ghci`があればそれも)は対話用のimportを含み、`cabal repl`で読み込むと失敗することがあるため、`.tricorder.yaml`で`-ignore-dot-ghci`を指定している。

## ライブラリの追加

`myapp.cabal`の`build-depends`に足す。

> [!NOTE]
> パッケージはnixpkgs経由で取得し、Hackageからは取得しない。
>
> - `cabal.project`にもHackageを参照させないように設定済み
> - Web側(`web/pomodoro.cabal`)は例外で、`web/cabal.project`でmisoをgitから取得し、それ以外はHackageから取得する

## Release (GitHub Pages)

### 1. Cachixの準備

- [Cachix](https://app.cachix.org/)で`taneware`という名前のキャッシュを作る
- キャッシュの書き込み用トークンをGitHub Secretsの`CACHIX_AUTH_TOKEN`に登録する

> [!NOTE]
> GHC JSクロスコンパイラはcache.nixos.orgに無く、ソースからのビルドは時間がかかるため、Cachixを利用している。

### 2. GitHub Pagesの設定

1. GitHub Pages --> Build and deployment --> SourceをGitHub Actionsに
1. Actions --> Workflow permissions --> Read and write permissions
