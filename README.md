![jcode for Termux](assets/banner.png)

# jcode for Termux (Android aarch64)

**Unofficial native build of [1jehuang/jcode](https://github.com/1jehuang/jcode) for Termux on Android.**
Upstream ships glibc binaries; this repo ships a **bionic** build produced on-device, so `jcode` actually starts on a phone.

[한국어](README.ko.md) · [日本語](README.ja.md) · [简体中文](README.zh-CN.md)

![jcode running in Termux](assets/screenshot.png)

## Why this exists

On Android 10+ the kernel refuses to `execve()` binaries that live in an app's data directory. Termux works around this by redirecting every exec to `/system/bin/linker64`, which only understands bionic. A glibc binary — including every upstream `jcode-linux-aarch64` release — therefore fails before `main()`:

```
$ jcode
Could not find a PHDR: broken executable?        # or: Segmentation fault
```

Things that do **not** fix it on current Android (17 / SDK 37): patching `PT_INTERP` to Termux's glibc loader, injecting a `PT_PHDR`, `glibc-runner`, enabling `termux-exec-glibc`, or running under proot-distro (proot's own `execve` is denied for the same reason).

What works: compile jcode against bionic with Termux's own Rust toolchain. That is what this repo publishes.

## Install

```bash
curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-termux/main/install.sh | bash
```

The script downloads `jcode-termux-aarch64.tar.gz` from the latest release, unpacks it to `$PREFIX/lib/jcode`, and writes a launcher to `$PREFIX/bin/jcode`.

Requirements: Termux (aarch64), `curl`, `tar`. No glibc, no proot, no root.

## Connect a model

jcode speaks the OpenAI-compatible protocol, so any provider works. Example with DeepSeek:

```bash
printf '%s' "$DEEPSEEK_API_KEY" | jcode provider add deepseek \
  --base-url https://api.deepseek.com/v1 \
  --model deepseek-flash \
  --api-key-stdin --set-default
```

Check it end-to-end:

```bash
jcode --provider-profile deepseek run 'reply with one word: ok'
```

Anthropic, OpenAI, OpenRouter, Groq, Mistral, Ollama, LM Studio and friends are built in — `jcode login --provider <name>`, or `/model` inside the TUI.

## Use

```bash
jcode                      # interactive TUI
jcode run "fix the failing test"   # one-shot, non-interactive
jcode --resume <id>        # resume a session
jcode provider list        # configured provider profiles
jcode mcp list             # MCP servers
```

Config lives in `~/.jcode/config.toml`; provider keys live in `~/.config/jcode/*.env` with `600` permissions.

## What works / what is stubbed

| Area | Status |
|---|---|
| TUI (ratatui), streaming, tools, MCP, sessions, resume | ✅ verified on device |
| HTTPS providers (rustls + ring) | ✅ |
| File edits, bash tool, subagents/swarm, memory | ✅ (Swarms are RAM-bound on a phone — start with 1–2 agents) |
| Codemode (embedded QuickJS sandbox) | ❌ stubbed out — `rquickjs-sys` has no Android bindings |
| Clipboard integration (`arboard`) | ❌ stubbed out — no Android backend; copy falls back to file/selection output |
| PDF ingestion, AWS Bedrock | ❌ not compiled (`--no-default-features`) |
| Auto-update | ❌ disabled (`JCODE_NO_AUTO_UPDATE=1`) — the upstream asset is glibc and would break the install |

Details: [docs/LIMITATIONS.md](docs/LIMITATIONS.md).

## Build it yourself

```bash
pkg install rust clang cmake make git
git clone https://github.com/sovit79/jcode-termux.git
cd jcode-termux
./build.sh
```

`build.sh` clones upstream at the pinned commit `c7c2d52`, applies
[`patches/0001-android-termux-support.patch`](patches/0001-android-termux-support.patch), and builds:

```bash
JCODE_PARALLEL_FRONTEND=0 CARGO_BUILD_JOBS=3 \
  cargo build --release --no-default-features --bin jcode
```

The patch does three things:

1. `rustls` TLS backend `aws_lc_rs` → `ring` (drops the `aws-lc-sys` cmake/bindgen build).
2. Codemode disabled on Android the same way upstream already disables it on FreeBSD (`rquickjs-sys` ships no Android bindings).
3. Vendors `arboard` with a no-op Android backend.

Expect 40–120 minutes on a phone and ~6 GB in `target/`. Build with 3 jobs if you have ~3 GB of free RAM; single rustc units peak near 2 GB.

## Uninstall

```bash
rm -f "$PREFIX/bin/jcode"
rm -rf "$PREFIX/lib/jcode"
rm -rf ~/.jcode ~/.config/jcode   # config, sessions, provider keys
```

## Related projects

- [sovit79/jcode-alibaba-token-plan](https://github.com/sovit79/jcode-alibaba-token-plan) — the same token-plan key wired into the jcode coding agent (Windows-verified, five traps documented)
- Write-up: https://sovit79.github.io/jcode-alibaba-token-plan/

## Credits and license

jcode is © 2025 Jeremy Huang, MIT licensed — see [LICENSE](LICENSE) and [NOTICE](NOTICE).
This repository only adds Android/Termux packaging and the build patch; the agent itself is upstream's work.
Binary releases here are unmodified upstream code compiled for `aarch64-linux-android`, distributed under the same MIT terms.
