# wezterm-builds

Pinned [WezTerm](https://github.com/wezterm/wezterm) builds at fixed URLs, so setup scripts can check them by hash. Every release lists the SHA-256 of its file in the release notes.

## Unmodified copies

WezTerm publishes newer builds only as nightly files that are replaced in place. Releases named after a nightly version (Windows, and `linux-*` for the Linux AppImage) are byte-for-byte copies of the upstream asset.

## macOS software rendering build

Releases ending in `-softgl` are built from an upstream commit with one small patch, `macos/patches/0001-macos-software-opengl-fallback.patch`. Upstream WezTerm on macOS asks only for a hardware OpenGL renderer, so it cannot open a window on a Mac without one, such as macOS in a virtual machine. The patch keeps that request first and, when it fails, falls back to the CPU renderer built into macOS (`kCGLRendererGenericFloatID`). Macs with a GPU behave as upstream does.

`macos/build.sh COMMIT OUTDIR` makes the build on a Mac with the Xcode command line tools: a universal (x86_64 and arm64) `WezTerm.app`, signed ad hoc, zipped. The release notes name the upstream commit.

The fallback follows the approach in [macos-hackintosh-terminals](https://github.com/Michael-Matta1/macos-hackintosh-terminals) (MIT).

WezTerm is by Wez Furlong and is released under the MIT license (see `LICENSE.md`).
