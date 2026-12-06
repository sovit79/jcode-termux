![jcode for Termux](assets/banner.png)

# Termux용 jcode (Android aarch64)

**[1jehuang/jcode](https://github.com/1jehuang/jcode)의 비공식 Android/Termux 네이티브 빌드입니다.**
업스트림은 glibc 바이너리만 배포해서 안드로이드에서 실행되지 않습니다. 이 저장소는 폰에서 직접 컴파일한 **bionic** 빌드를 배포합니다.

[English](README.md) · [日本語](README.ja.md) · [简体中文](README.zh-CN.md)

![Termux에서 실행 중인 jcode](assets/screenshot.png)

## 왜 필요한가

Android 10+ 커널은 앱 데이터 디렉터리의 바이너리 `execve()`를 거부합니다. Termux는 모든 exec를 `/system/bin/linker64`로 우회하는데, 이 로더는 bionic 전용입니다. 그래서 glibc 바이너리(업스트림 `jcode-linux-aarch64` 포함)는 `main()` 전에 죽습니다.

```
$ jcode
Could not find a PHDR: broken executable?        # 또는: Segmentation fault
```

최신 안드로이드(17 / SDK 37)에서 **효과 없었던** 방법들: Termux glibc 로더로 `PT_INTERP` 패치, `PT_PHDR` 주입, `glibc-runner`, `termux-exec-glibc`, proot-distro(같은 이유로 proot의 `execve`도 거부됨).

**효과 있었던 방법**: Termux 자체 Rust 툴체인으로 bionic 대상 컴파일. 이 저장소가 그 결과물입니다.

## 설치

```bash
curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-termux/main/install.sh | bash
```

스크립트가 최신 릴리스의 `jcode-termux-aarch64.tar.gz`를 받아 `$PREFIX/lib/jcode`에 풀고, `$PREFIX/bin/jcode` 런처를 만듭니다.

필요: Termux(aarch64), `curl`, `tar`. glibc·proot·루트 불필요.

## 모델 연결

jcode는 OpenAI 호환 API를 지원하므로 어떤 제공자든 됩니다. DeepSeek 예시:

```bash
printf '%s' "$DEEPSEEK_API_KEY" | jcode provider add deepseek \
  --base-url https://api.deepseek.com/v1 \
  --model deepseek-flash \
  --api-key-stdin --set-default

jcode --provider-profile deepseek run '한 단어로만 답해: ok'
```

Anthropic, OpenAI, OpenRouter, Groq, Mistral, Ollama, LM Studio 등은 내장: `jcode login --provider <이름>` 또는 TUI에서 `/model`.

## 사용

```bash
jcode                              # 대화형 TUI
jcode run "실패한 테스트 고쳐줘"     # 한 번만 실행
jcode --resume <id>                # 세션 이어서
jcode provider list                # 설정된 프로파일
jcode mcp list                     # MCP 서버
```

설정은 `~/.jcode/config.toml`, API 키는 `~/.config/jcode/*.env`(600 권한).

## 되는 것 / 안 되는 것

| 영역 | 상태 |
|---|---|
| TUI(ratatui), 스트리밍, 도구, MCP, 세션/재개 | ✅ 실기기 검증 |
| HTTPS 제공자 (rustls + ring) | ✅ |
| 파일 편집, bash 도구, 서브에이전트/스웜, 메모리 | ✅ (스웜은 폰 메모리 한계 — 1~2개부터) |
| Codemode (내장 QuickJS 샌드박스) | ❌ 비활성 — `rquickjs-sys`에 Android 바인딩 없음 |
| 클립보드(arboard) | ❌ 비활성 — Android 백엔드 없음, 복사는 파일/선택 출력으로 대체 |
| PDF 처리, AWS Bedrock | ❌ 미포함 (`--no-default-features`) |
| 자동 업데이트 | ❌ 끔 (`JCODE_NO_AUTO_UPDATE=1`) — 업스트림은 glibc라 설치가 깨짐 |

자세한 내용: [docs/LIMITATIONS.md](docs/LIMITATIONS.md).

## 직접 빌드

```bash
pkg install rust clang cmake make git
git clone https://github.com/sovit79/jcode-termux.git
cd jcode-termux
./build.sh
```

`build.sh`는 업스트림을 고정 커밋 `c7c2d52`로 받아 [패치](patches/0001-android-termux-support.patch)를 적용하고 빌드합니다:

```bash
JCODE_PARALLEL_FRONTEND=0 CARGO_BUILD_JOBS=3 \
  cargo build --release --no-default-features --bin jcode
```

패치 내용:
1. `rustls` TLS 백엔드 `aws_lc_rs` → `ring` (`aws-lc-sys`의 cmake/bindgen 빌드 제거)
2. Codemode를 FreeBSD와 같은 방식으로 Android에서 비활성
3. `arboard`를 Android no-op 백엔드로 벤더링

폰에서 40~120분, `target/` 약 6GB. 여유 메모리 3GB면 jobs=3, 단일 rustc가 2GB까지 씁니다.

## 삭제

```bash
rm -f "$PREFIX/bin/jcode"
rm -rf "$PREFIX/lib/jcode"
rm -rf ~/.jcode ~/.config/jcode   # 설정·세션·키
```

## 관련 프로젝트

- [sovit79/jcode-alibaba-token-plan](https://github.com/sovit79/jcode-alibaba-token-plan) — 같은 token-plan 키를 jcode 코딩 에이전트에 연결 (Windows 검증, 5함정 기록)
- 배경 글: https://sovit79.github.io/jcode-alibaba-token-plan/

## 크레딧 및 라이선스

jcode © 2025 Jeremy Huang, MIT — [LICENSE](LICENSE), [NOTICE](NOTICE).
이 저장소는 Android/Termux 패키징과 빌드 패치만 추가합니다. 에이전트 자체는 업스트림 저작물입니다.
바이너리 릴리스는 `aarch64-linux-android`로 컴파일한 업스트림 코드 그대로이며 같은 MIT 조건으로 배포합니다.
