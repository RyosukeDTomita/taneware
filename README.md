# taneware

[![test](https://github.com/RyosukeDTomita/taneware/actions/workflows/test.yml/badge.svg)](https://github.com/RyosukeDTomita/taneware/actions/workflows/test.yml)
[![pages](https://github.com/RyosukeDTomita/taneware/actions/workflows/pages.yml/badge.svg)](https://github.com/RyosukeDTomita/taneware/actions/workflows/pages.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/RyosukeDTomita/taneware/badge)](https://scorecard.dev/viewer/?uri=github.com/RyosukeDTomita/taneware)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

## ABOUT

音を鳴らさず、画面で知らせる[Haskell](https://www.haskell.org/)製のポモドーロタイマー。

画面は[miso](https://github.com/dmjio/miso)で書き、GHCのJavaScriptバックエンドでブラウザ向けにビルドしている。

https://ryosukedtomita.github.io/taneware/

---

## HOW TO USE

1. [https://ryosukedtomita.github.io/taneware/](https://ryosukedtomita.github.io/taneware/)を開く。
1. 「この25分でやること」にやることを書き、時間(1〜60分、初期値25分)を指定する。
1. 「宣言して開始」を押すと、常に最前面の小窓(Document Picture-in-Picture)が開く。
1. 時間になると小窓が赤と黄色で点滅し、タブのタイトルが「⏰ 時間です」に変わり、音の鳴らない通知が届く。
1. 「次の宣言へ」で次のポモドーロに進む。

- 残り時間は一周60分の扇形と数字(`mm:ss`)で表示する。
- やることが空白だけの場合は開始できない。
- 指定した時間はブラウザ(`localStorage`)に保存され、次回も同じ時間で始まる。
- タイマーを動かしているタブは閉じないこと。裏タブでもずれないように、時間はWeb Workerの通知ごとに現在時刻との差で計算している。

### supported

| ブラウザ | 対応 |
| --- | --- |
| Chrome | ✅ |
| Edge | ✅ |

小窓にはDocument Picture-in-Picture APIを使うため、Chrome / Edge以外では小窓が開かない。

> [!TIP]
> macOSで通知を残すには、システム設定 → 通知 → Google Chromeの通知スタイルを「通知パネル」にする。

---

## For Developer Memo

### ディレクトリ構成

| パス | 内容 |
| --- | --- |
| `src/Timer.hs` | 状態遷移(純粋なロジック、`test/Spec.hs`でテストする) |
| `web/app/Main.hs` | misoの画面 |
| `web/static/` | PiPと通知の薄いJSラッパー、Web Worker |
| `web/public/` | `make build`の成果物(Git管理外)。GitHub Actionsでビルドして公開する |

### Initial Set Up

```shell
nix develop
# direnvを使う場合
direnv allow
```

> [!NOTE]
> devShellに含まれるtricorderはhaskell.nixでビルドされるため、キャッシュ(`cache.iog.io` / `tweag-tricorder.cachix.org`)が使えないとGHCからのソースビルドになる。
> 初回の`nix develop`で`flake.nix`の`nixConfig`を受け入れるか、`nix.conf`に`extra-substituters` / `extra-trusted-public-keys`を追加しておく。

### build web

GHC JSバックエンドの環境はflakeとは別に`web/shell.nix`で用意している。

```shell
cd web
nix-shell    # 初回はGHC JSクロスコンパイラのビルドに時間がかかる
cabal update
make build   # web/static/ とビルドした all.js を web/public/ にまとめる
make serve   # http://127.0.0.1:8000/
```

> [!TIP]
> `http://127.0.0.1:8000/?seconds=60`のように`?seconds=`を付けると、指定した秒数で終わるので動作確認しやすい。

> [!NOTE]
> PiPと通知はlocalhostかHTTPSでしか動かないため、`file://`で開かず`make serve`を使う。

### run test

`src/Timer.hs`はブラウザに依存しないので、ネイティブのGHCでテストできる。

```shell
runghc -isrc test/Spec.hs
# nix上でビルドしてtest-suiteを実行する(CIと同じ)
nix flake check
```

### formatter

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

### tricorder

ファイル変更を監視し、lib/testを継続的にビルド・テストする(devShellに同梱)。設定は`.tricorder.yaml`。

```shell
tricorder ui
# 非対話で確認する場合
tricorder start
tricorder status
tricorder test suites
```

> [!NOTE]
> `.ghci`(ユーザーの`~/.ghci`があればそれも)は対話用のimportを含み、`cabal repl`で読み込むと失敗することがあるため、`.tricorder.yaml`で`-ignore-dot-ghci`を指定している。

### hoogle

devShellには依存ライブラリのドキュメント込みのHoogleが入っている。

```shell
hoogle server --local
```

### ライブラリの追加

- `myapp.cabal`の`build-depends`に足す。
  - `direnv`不使用の場合には再度`nix develop`する
  - `flake.nix`のdevShellは`hpkgs.shellFor`で`.cabal`から依存を読む
- パッケージはnixpkgs経由で取得し、Hackageからは取得しない。
  - `cabal.project`にもHackageを参照させないように設定済み
  - Web側(`web/pomodoro.cabal`)は例外で、`web/cabal.project`でmisoをgitから取得し、それ以外はHackageから取得する

### GHCのバージョンを上げる

`flake.nix`の`ghcVersion`を変更する(`hpkgs` / `treefmt.nix`のormolu・hlintはここを参照する)。
`myapp.cabal`の`base`の下限も合わせて変更する。
Web側のGHCは`web/shell.nix`の`ghc9122`で別に指定している。

### Release (GitHub Pages)

`main`の`web/`か`src/Timer.hs`が変わると、`.github/workflows/pages.yml`がGitHub Actions上で`make build`を実行し、`web/public/`をGitHub Pagesにデプロイする。
`web/public/`はビルドの成果物なのでGit管理しない。

#### 1. Cachixの準備

GHC JSクロスコンパイラはcache.nixos.orgに無く、ソースからのビルドは数時間かかる。
そのため、初回のビルド結果を自前のCachix(`taneware`)にpushし、2回目以降はそこから取得する。

- [Cachix](https://app.cachix.org/)で`taneware`という名前のキャッシュを作る
- キャッシュの書き込み用トークンをGitHub Secretsの`CACHIX_AUTH_TOKEN`に登録する

#### 2. 初回のビルド

初回のビルドはクロスコンパイラをソースからビルドするため、数時間かかる(`timeout-minutes`は上限の360分)。
ジョブが終わるとビルド結果がCachixにpushされ、次からはキャッシュから取得する。
misoなどのcabal依存は`actions/cache`でキャッシュする。

`web/shell.nix`のnixpkgsを変えるとクロスコンパイラが変わるため、次のビルドは再び初回と同じ時間がかかる。
