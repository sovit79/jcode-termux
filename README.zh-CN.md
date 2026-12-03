![jcode for Termux](assets/banner.png)

# Termux 版 jcode（Android aarch64）

**[1jehuang/jcode](https://github.com/1jehuang/jcode) 的非官方 Android/Termux 原生构建。**
上游只发布 glibc 二进制，在 Android 上无法启动。本仓库发布在手机上直接编译的 **bionic** 构建。

[English](README.md) · [한국어](README.ko.md) · [日本語](README.ja.md)

![在 Termux 中运行的 jcode](assets/screenshot.png)

## 为什么需要

Android 10 及以上的内核拒绝执行应用数据目录中的二进制（`execve()`）。Termux 将所有 exec 重定向到 `/system/bin/linker64`（仅支持 bionic），因此 glibc 二进制在 `main()` 之前就崩溃。

```
$ jcode
Could not find a PHDR: broken executable?        # 或 Segmentation fault
```

在最新 Android（17 / SDK 37）上**无效**的做法：把 `PT_INTERP` 改为 Termux 的 glibc 加载器、注入 `PT_PHDR`、`glibc-runner`、`termux-exec-glibc`、proot-distro（proot 的 `execve` 同样被拒绝）。

**有效**的做法：用 Termux 自带的 Rust 工具链编译 bionic 目标。

## 安装

```bash
curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-termux/main/install.sh | bash
```

脚本会下载最新 release 的 `jcode-termux-aarch64.tar.gz`，解压到 `$PREFIX/lib/jcode`，并生成 `$PREFIX/bin/jcode` 启动器。

需要：Termux（aarch64）、`curl`、`tar`。不需要 glibc、proot 或 root。

## 连接模型

支持 OpenAI 兼容 API。以 DeepSeek 为例：

```bash
printf '%s' "$DEEPSEEK_API_KEY" | jcode provider add deepseek \
  --base-url https://api.deepseek.com/v1 \
  --model deepseek-flash \
  --api-key-stdin --set-default

jcode --provider-profile deepseek run '只回答一个词: ok'
```

Anthropic、OpenAI、OpenRouter、Groq、Mistral、Ollama、LM Studio 等内置：`jcode login --provider <名称>`，或在 TUI 里用 `/model`。

## 使用

```bash
jcode                              # 交互式 TUI
jcode run "修复失败的测试"          # 单次执行
jcode --resume <id>                # 恢复会话
jcode provider list                # 配置列表
jcode mcp list                     # MCP 服务器
```

配置在 `~/.jcode/config.toml`，密钥在 `~/.config/jcode/*.env`（600 权限）。

## 可用 / 已剔除

| 功能 | 状态 |
|---|---|
| TUI（ratatui）、流式输出、工具、MCP、会话 | ✅ 真机验证 |
| HTTPS 提供商（rustls + ring） | ✅ |
| 文件编辑、bash 工具、子代理/swarm、记忆 | ✅（swarm 受手机内存限制，先 1~2 个） |
| Codemode（内置 QuickJS） | ❌ 关闭 — `rquickjs-sys` 无 Android 绑定 |
| 剪贴板（arboard） | ❌ 关闭 — 无 Android 后端 |
| PDF、AWS Bedrock | ❌ 未编译（`--no-default-features`） |
| 自动更新 | ❌ 关闭（`JCODE_NO_AUTO_UPDATE=1`） |

详见 [docs/LIMITATIONS.md](docs/LIMITATIONS.md)。

## 自行构建

```bash
pkg install rust clang cmake make git
git clone https://github.com/sovit79/jcode-termux.git
cd jcode-termux
./build.sh
```

以固定提交 `c7c2d52` 拉取上游并应用[补丁](patches/0001-android-termux-support.patch)后构建：

```bash
JCODE_PARALLEL_FRONTEND=0 CARGO_BUILD_JOBS=3 \
  cargo build --release --no-default-features --bin jcode
```

补丁内容：(1) rustls 的 `aws_lc_rs` → `ring`；(2) 在 Android 上关闭 Codemode；(3) 为 `arboard` 增加 no-op Android 后端。

手机上约 40~120 分钟，`target/` 约 6GB。

## 卸载

```bash
rm -f "$PREFIX/bin/jcode"
rm -rf "$PREFIX/lib/jcode"
rm -rf ~/.jcode ~/.config/jcode
```

## 致谢与许可

jcode © 2025 Jeremy Huang，MIT 许可 — [LICENSE](LICENSE)、[NOTICE](NOTICE)。
本仓库只添加 Android/Termux 打包与构建补丁，代理本身是上游作品。
