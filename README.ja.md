![jcode for Termux](assets/banner.png)

# Termux 版 jcode (Android aarch64)

**[1jehuang/jcode](https://github.com/1jehuang/jcode) の非公式 Android/Termux ネイティブビルドです。**
上流は glibc バイナリのみ配布しており Android では起動しません。このリポジトリは端末上でコンパイルした **bionic** ビルドを配布します。

[English](README.md) · [한국어](README.ko.md) · [简体中文](README.zh-CN.md)

![Termux で動作中の jcode](assets/screenshot.png)

## なぜ必要か

Android 10 以降のカーネルはアプリデータ領域のバイナリの `execve()` を拒否します。Termux はすべての exec を `/system/bin/linker64`（bionic 専用）へ迂回させるため、glibc バイナリは `main()` の前に落ちます。

```
$ jcode
Could not find a PHDR: broken executable?        # または Segmentation fault
```

最新 Android (17 / SDK 37) で **効果がなかった**方法: `PT_INTERP` を Termux の glibc ローダへパッチ、`PT_PHDR` 注入、`glibc-runner`、`termux-exec-glibc`、proot-distro（proot の `execve` も同じ理由で拒否）。

**効果があった**方法: Termux の Rust ツールチェーンで bionic 向けにコンパイルすること。

## インストール

```bash
curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-termux/main/install.sh | bash
```

最新リリースの `jcode-termux-aarch64.tar.gz` を `$PREFIX/lib/jcode` に展開し、`$PREFIX/bin/jcode` ランチャーを作成します。

必要: Termux (aarch64), `curl`, `tar`。glibc・proot・root 不要。

## モデル接続

OpenAI 互換 API に対応。DeepSeek の例:

```bash
printf '%s' "$DEEPSEEK_API_KEY" | jcode provider add deepseek \
  --base-url https://api.deepseek.com/v1 \
  --model deepseek-flash \
  --api-key-stdin --set-default

jcode --provider-profile deepseek run '一語で答えろ: ok'
```

Anthropic / OpenAI / OpenRouter / Groq / Mistral / Ollama / LM Studio などは内蔵: `jcode login --provider <name>`、TUI では `/model`。

## 使い方

```bash
jcode                              # 対話 TUI
jcode run "失敗するテストを直して"    # ワンショット
jcode --resume <id>                # セッション再開
jcode provider list                # プロファイル一覧
jcode mcp list                     # MCP サーバー
```

設定は `~/.jcode/config.toml`、API キーは `~/.config/jcode/*.env` (600)。

## 動作するもの / スタブ

| 領域 | 状態 |
|---|---|
| TUI (ratatui)、ストリーミング、ツール、MCP、セッション | ✅ 実機検証済み |
| HTTPS プロバイダ (rustls + ring) | ✅ |
| ファイル編集、bash、サブエージェント/スワーム、メモリ | ✅ (スワームは端末メモリ次第、1〜2 体から) |
| Codemode (内蔵 QuickJS) | ❌ 無効 — `rquickjs-sys` に Android バインディングなし |
| クリップボード (arboard) | ❌ 無効 — Android バックエンドなし |
| PDF、AWS Bedrock | ❌ 未コンパイル (`--no-default-features`) |
| 自動更新 | ❌ 無効 (`JCODE_NO_AUTO_UPDATE=1`) |

詳細: [docs/LIMITATIONS.md](docs/LIMITATIONS.md).

## 自分でビルド

```bash
pkg install rust clang cmake make git
git clone https://github.com/sovit79/jcode-termux.git
cd jcode-termux
./build.sh
```

上流を固定コミット `c7c2d52` で取得し [パッチ](patches/0001-android-termux-support.patch) を適用してビルドします。

```bash
JCODE_PARALLEL_FRONTEND=0 CARGO_BUILD_JOBS=3 \
  cargo build --release --no-default-features --bin jcode
```

パッチ内容: (1) rustls の `aws_lc_rs` → `ring`、(2) Codemode を Android で無効化、(3) `arboard` に no-op Android バックエンドを追加。

端末で 40〜120 分、`target/` 約 6GB。

## アンインストール

```bash
rm -f "$PREFIX/bin/jcode"
rm -rf "$PREFIX/lib/jcode"
rm -rf ~/.jcode ~/.config/jcode
```

## クレジットとライセンス

jcode © 2025 Jeremy Huang, MIT — [LICENSE](LICENSE), [NOTICE](NOTICE)。
本リポジトリは Android/Termux 向けパッケージングとビルドパッチのみを追加します。
