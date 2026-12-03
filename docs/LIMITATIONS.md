# Limitations of the Android/Termux build

Everything here was measured on a Galaxy Z Fold7 running Android 17 (SDK 37),
Termux from Google Play, aarch64, no root.

## Why the upstream binary cannot be used

1. Android denies `execve()` for files under `/data/data/<app>/files/home`
   (SELinux W^X). Termux's `libtermux-exec.so` intercepts every exec and
   redirects it to `/system/bin/linker64`.
2. Bionic's `linker64` only speaks bionic. Given a glibc ELF, it either
   rejects the file (`Could not find a PHDR: broken executable?`) or loads it
   far enough to fail on `libc.so.6` / `libtinfo.so.6`.
3. Running the glibc loader directly is blocked by the same rule, so the
   loader needs the redirect; through the redirect it starts and then
   segfaults, because bionic's auxv/entry contract is not what glibc's
   `ld.so` expects.

Measured dead ends (all reproduced, none is device-specific folklore):

| Attempt | Result |
|---|---|
| `patchelf --set-interpreter $PREFIX/glibc/lib/ld-linux-aarch64.so.1` | `CANNOT LINK EXECUTABLE ... libc.so.6 not found` |
| Inject `PT_PHDR` into glibc `ld.so`, then run it | `Segmentation fault` at loader start |
| `glibc-runner <binary>` | same segfault / `Permission denied` |
| `LD_PRELOAD=libtermux-exec-glibc.so` + glibc `ld.so` | bionic linker tries to resolve glibc `libc.so.6` for the preload |
| proot-distro (Ubuntu 24.04, 25.x images) | `proot error: execve("/usr/bin/bash"): Permission denied` — proot cannot use the linker64 redirect |
| `TERMUX_EXEC_OPTOUT=1` + direct exec of any ELF | `Permission denied` |

The only working path is a native bionic binary. Hence this repo.

## What is stubbed out

* **Codemode** (`jcode-codemode`, embedded QuickJS via `rquickjs-sys`):
  `rquickjs-sys` ships bindings only for desktop targets, and generating them
  needs `bindgen` + libclang. Upstream already has a feature-off path for
  FreeBSD; the patch extends that `cfg` to `android`. The tool reports
  "codemode is not available" instead of failing the build.
* **Clipboard** (`arboard` 3.6): the crate has linux/windows/macos backends
  only, so it does not compile for `target_os = "android"`. The vendored copy
  adds a no-op Android backend: `Clipboard::new()` returns
  `Error::ClipboardNotSupported`, which jcode already treats as "no
  clipboard" and falls back to printing the selection.
* **PDF ingestion and AWS Bedrock**: compiled out with `--no-default-features`
  to avoid heavy native dependencies (`pdfium`, AWS SDK).

## Behaviour worth knowing on a phone

* Swarms spawn processes; each session costs RAM. Start with
  `[agents] max_concurrent = 1` and raise it slowly.
* The TUI assumes a real TTY. Running it from a non-interactive parent fails
  fast with `jcode TUI requires an interactive terminal` — that is expected.
* Auto-update is disabled (`JCODE_NO_AUTO_UPDATE=1` in the launcher). Running
  `jcode update` would fetch the glibc release asset and break the install.
  To upgrade, install a newer release from this repo.
* Sessions and config live in `~/.jcode` and `~/.config/jcode`; they survive
  reinstall.

## Rebuild notes

Build with `CARGO_BUILD_JOBS=3` on a device with ~3 GB free RAM; individual
rustc units peak near 2 GB. `target/` reaches ~6 GB. Building takes 40-120
minutes and the phone gets hot — plug it in.
