#!/usr/bin/env bash
# Remakes the screenshots with a clean KOReader, public domain books and made-up reading data.
# Nothing comes from a real device. Needs Docker. Downloads stay in .cache.
set -euo pipefail
cd "$(dirname "${BASH_SOURCE[0]}")"

KOREADER=v2026.07.1
BOOKS=(
  arthur-conan-doyle_the-hound-of-the-baskervilles bram-stoker_dracula h-g-wells_the-time-machine
  herman-melville_moby-dick jane-austen_pride-and-prejudice mary-shelley_frankenstein
  oscar-wilde_the-picture-of-dorian-gray robert-louis-stevenson_treasure-island
)
PLUGINS=(
  https://github.com/doctorhetfield-cmd/simpleui.koplugin/releases/download/3.2.1/simpleui.koplugin.zip
  https://github.com/xblain/annotationsviewer.koplugin/releases/download/v0.5.1/annotationsviewer.koplugin.zip
)
case "$(uname -m)" in arm64 | aarch64) arch=arm64 ;; *) arch=x86_64 ;; esac

mkdir -p .cache/books .cache/plugins
[[ -d .cache/koreader ]] || {
  mkdir .cache/unpack
  curl -fsSL "https://github.com/koreader/koreader/releases/download/$KOREADER/koreader-linux-$arch-$KOREADER.tar.xz" | tar xJ -C .cache/unpack
  mv .cache/unpack/lib/koreader .cache/koreader
  rm -r .cache/unpack
}
for url in "${PLUGINS[@]}"; do
  name="$(basename "$url" .zip)"
  [[ -d ".cache/plugins/$name" ]] || {
    curl -fsSL "$url" -o ".cache/$name.zip"
    unzip -qo ".cache/$name.zip" -d ".cache/plugins/$name"
    # Some releases have the plugin folder in the zip, some only its files.
    if [[ -d ".cache/plugins/$name/$name" ]]; then
      mv ".cache/plugins/$name/$name" .cache/plugins/tmp && rm -r ".cache/plugins/$name" && mv .cache/plugins/tmp ".cache/plugins/$name"
    fi
  }
done
[[ -d .cache/plugins/wireguard.koplugin ]] ||
  git clone -q --depth 1 https://github.com/wtb04/wireguard.koplugin .cache/plugins/wireguard.koplugin
for book in "${BOOKS[@]}"; do
  [[ -d ".cache/books/$book" ]] || git clone -q --depth 1 "https://github.com/standardebooks/$book" ".cache/books/$book"
done

docker build -q -t koreader-screenshots . >/dev/null
work="$(mktemp -d)"
trap 'rm -r "$work"' EXIT
mkdir "$work/out" "$work/books"
cp -r .cache/koreader "$work/koreader"
cp -r .cache/plugins/* "$work/koreader/plugins/"
mkdir -p "$work/koreader/patches"
cp ../../2-reader-*.lua ../../2-simpleui-*.lua 1-demo-settings.lua 2-demo.lua "$work/koreader/patches/"

run() { docker run --rm --network none -v "$work:/demo" -v "$work/books:/books" -v "$PWD:/src:ro" koreader-screenshots "$@"; }
run python3 /src/books.py /src/.cache/books /books
run bash /src/shoot.sh setup
for scene in home tabs stats buttons hold reader; do run bash /src/shoot.sh "$scene" & done
wait
[[ -z "${KEEP_LOGS:-}" ]] || cp "$work"/log-*.txt "$KEEP_LOGS"
run bash -c "mogrify -colors 256 /demo/out/*.png"
cp "$work"/out/*.png ..
