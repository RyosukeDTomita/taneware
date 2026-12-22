# GHC JSバックエンドの開発環境。初回はクロスコンパイラをソースからビルドするため時間がかかる。
let
  src = fetchTarball "https://github.com/NixOS/nixpkgs/archive/ac62194c3917d5f474c1a844b6fd6da2db95077d.tar.gz";
  native = import src { };
  # クロス側ではNode.jsやEmscriptenが別物として作り直されるため、
  # バイナリキャッシュにある通常版に差し替えてビルド時間を減らす。
  pkgs = import src {
    overlays = [
      (_final: _prev: {
        inherit (native)
          nodejs
          nodejs-slim
          nodejs_22
          nodejs-slim_22
          emscripten
          ;
      })
    ];
  };
in
native.mkShell {
  packages = [
    pkgs.pkgsCross.ghcjs.haskell.packages.ghc9122.ghc
    native.cabal-install
  ];
  # Emscriptenはキャッシュに書き込むが、Nixストアは読み取り専用なのでコピーして使う。
  shellHook = ''
    export EM_CACHE="$PWD/.em-cache"
    if [ ! -d "$EM_CACHE" ]; then
      cp -r ${native.emscripten}/share/emscripten/cache "$EM_CACHE"
      chmod -R u+w "$EM_CACHE"
    fi
  '';
}
