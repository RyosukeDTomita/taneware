JS = --with-compiler=javascript-unknown-ghcjs-ghc --with-hc-pkg=javascript-unknown-ghcjs-ghc-pkg

.PHONY: build serve

# GHC JSバックエンドは shell.nix にしか無い。`nix develop`(direnv)など、
# コンパイラが PATH に無い環境から呼ばれたら nix-shell に入り直す。
ifeq ($(shell command -v javascript-unknown-ghcjs-ghc 2>/dev/null),)
build:
	nix-shell --run "$(MAKE) build"
else
build:
	cabal build $(JS) exe:pomodoro
	rm -rf public && cp -r static public
	cp "$$(cabal list-bin $(JS) exe:pomodoro | tail -n 1).jsexe/all.js" public/
endif

# PiP と通知は localhost か HTTPS でのみ動く
serve:
	python3 serve.py
