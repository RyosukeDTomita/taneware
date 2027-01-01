# taneware: a static web app for Pomodoro Timer

[![test](https://github.com/RyosukeDTomita/taneware/actions/workflows/test.yml/badge.svg)](https://github.com/RyosukeDTomita/taneware/actions/workflows/test.yml)
[![pages](https://github.com/RyosukeDTomita/taneware/actions/workflows/pages.yml/badge.svg)](https://github.com/RyosukeDTomita/taneware/actions/workflows/pages.yml)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/RyosukeDTomita/taneware/badge)](https://scorecard.dev/viewer/?uri=github.com/RyosukeDTomita/taneware)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

## ABOUT

Haskell製ポモドーロアプリ

画面は[miso](https://github.com/dmjio/miso)で書き、GHCのJavaScriptバックエンドでブラウザ向けにビルドしている。

### Features

職場での使いやすさを追求している。

- 音を鳴らさず、画面をPicture-in-Pictureで開き常に最前面に配置し、時間がくると点滅して知らせる
- 静的なWebアプリ。[GitHub Pages](https://ryosukedtomita.github.io/taneware/)でホストしている。
  - やることの入力内容は保存しない(時間と明暗の設定だけブラウザに保存する)
  - インストール不要

### supported

Picture-in-Pictureに対応しているブラウザ

| ブラウザ | 対応 |
| --- | --- |
| Chrome | ✅ |
| Edge | ✅ |
| Firefox | ✅ (151以降) |
| Safari | ❌ |

---

## HOW TO USE

1. [https://ryosukedtomita.github.io/taneware/](https://ryosukedtomita.github.io/taneware/)を開く。
1. 「What will you do in 25 minutes?」の下にやることを書き、時間(5〜60分、初期値25分)を指定する。
1. 「Commit & Start」を押すと、常に最前面の小窓(Document Picture-in-Picture)が開く。
1. 指定した時間はブラウザ(`localStorage`)に保存され、次回も同じ時間で始まる。

> [!TIP]
> macOSで通知を残すには、システム設定 → 通知 → Google Chromeの通知スタイルを「通知パネル」にする。

---

## For Developer Memo

開発者向けの情報は[CONTRIBUTING.md](CONTRIBUTING.md)を参照。
