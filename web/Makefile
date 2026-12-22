# `nix-shell` の中で実行する
JS = --with-compiler=javascript-unknown-ghcjs-ghc --with-hc-pkg=javascript-unknown-ghcjs-ghc-pkg

.PHONY: build serve

build:
	cabal build $(JS) exe:pomodoro
	rm -rf public && cp -r static public
	cp "$$(cabal list-bin $(JS) exe:pomodoro | tail -n 1).jsexe/all.js" public/

# PiP と通知は localhost か HTTPS でのみ動く
serve:
	python3 -m http.server 8000 --bind 127.0.0.1 --directory public
