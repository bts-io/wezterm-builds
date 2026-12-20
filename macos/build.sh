#!/usr/bin/env bash
# Builds WezTerm for macOS from an upstream commit with patches/*.patch applied, as a universal
# (x86_64 + arm64) WezTerm.app zip, ad hoc signed. Run on a Mac with the Xcode command line tools.
#   macos/build.sh COMMIT OUTDIR
set -euo pipefail
commit=$1 out=$(cd "$2" && pwd)
here=$(cd "$(dirname "$0")" && pwd)
work=${WORK:-$HOME/wezterm-build}

command -v cargo >/dev/null || [[ -x $HOME/.cargo/bin/cargo ]] ||
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --profile minimal
export PATH=$HOME/.cargo/bin:$PATH
rustup target add x86_64-apple-darwin aarch64-apple-darwin >/dev/null

if [[ ! -d $work/.git ]]; then git clone -q https://github.com/wezterm/wezterm "$work"; fi
cd "$work"
git fetch -q origin
git checkout -q --force "$commit"
git clean -qfdx -e target
git submodule -q update --init --recursive
for p in "$here"/patches/*.patch; do git apply "$p"; done
# Link OpenSSL statically, so the app needs no Homebrew OpenSSL on the Mac that runs it.
v=$(grep -A1 '^name = "openssl-sys"' Cargo.lock | sed -n 's/^version = "\(.*\)"/\1/p')
for pkg in wezterm wezterm-gui wezterm-mux-server; do
  cargo add -q -p $pkg "openssl-sys@=$v" --features vendored
done
# wezterm-version runs git2 in its build script, which needs its own host copy.
cargo add -q -p wezterm-version --build "openssl-sys@=$v" --features vendored

export MACOSX_DEPLOYMENT_TARGET=10.12
for t in x86_64-apple-darwin aarch64-apple-darwin; do
  cargo build --release --target $t -p wezterm -p wezterm-gui -p wezterm-mux-server -p strip-ansi-escapes
done

ver=$(git -c core.abbrev=8 show -s --format='%cd-%h' --date=format:'%Y%m%d-%H%M%S' HEAD)
name=WezTerm-macos-$ver-softgl
stage=$(mktemp -d)/$name
mkdir -p "$stage"
cp -R assets/macos/WezTerm.app "$stage/"
app=$stage/WezTerm.app
rm -f "$app"/*.dylib
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources"
cp -R assets/shell-integration/* "$app/Contents/Resources/"
cp -R assets/shell-completion "$app/Contents/Resources/"
tic -xe wezterm -o "$app/Contents/Resources/terminfo" termwiz/data/wezterm.terminfo
for bin in wezterm wezterm-mux-server wezterm-gui strip-ansi-escapes; do
  lipo target/*/release/$bin -output "$app/Contents/MacOS/$bin" -create
done
codesign --force --deep --sign - "$app"
(cd "$(dirname "$stage")" && ditto -c -k --keepParent "$name" "$out/$name.zip")
shasum -a 256 "$out/$name.zip"
