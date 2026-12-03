#!/data/data/com.termux/files/usr/bin/bash
# jcode-termux installer — installs the prebuilt Android/Termux (aarch64, bionic) build.
#
#   curl -fsSL https://raw.githubusercontent.com/sovit79/jcode-termux/main/install.sh | bash
#
# Environment overrides:
#   JCODE_TERMUX_VERSION=v1.4.1   install a specific release tag
#   JCODE_TERMUX_DIR=<dir>        install directory (default: $PREFIX/lib/jcode)
set -euo pipefail

REPO="sovit79/jcode-termux"
VERSION="${JCODE_TERMUX_VERSION:-latest}"
LIBDIR="${JCODE_TERMUX_DIR:-${PREFIX:-/data/data/com.termux/files/usr}/lib/jcode}"
BINDIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
ASSET="jcode-termux-aarch64.tar.gz"

info() { printf '\033[1;34m%s\033[0m\n' "$*"; }
die() { printf '\033[1;31merror: %s\033[0m\n' "$*" >&2; exit 1; }

[ "$(uname -m)" = "aarch64" ] || die "this build is aarch64 only (found $(uname -m))"
command -v curl >/dev/null || die "curl is required: pkg install curl"
command -v tar  >/dev/null || die "tar is required: pkg install tar"

if [ "$VERSION" = "latest" ]; then
  URL="https://github.com/$REPO/releases/latest/download/$ASSET"
else
  URL="https://github.com/$REPO/releases/download/$VERSION/$ASSET"
fi

tmp="$(mktemp -d "$TMPDIR/jcode-termux.XXXXXX")"
trap 'rm -rf "$tmp"' EXIT

info "Downloading $URL"
curl -fL --retry 3 --progress-bar -o "$tmp/$ASSET" "$URL" || die "download failed"

info "Installing to $LIBDIR"
mkdir -p "$LIBDIR"
tar -xzf "$tmp/$ASSET" -C "$LIBDIR"
chmod 755 "$LIBDIR/jcode"

info "Writing launcher $BINDIR/jcode"
mkdir -p "$BINDIR"
cat > "$BINDIR/jcode" <<LAUNCHER
#!/data/data/com.termux/files/usr/bin/bash
# jcode (Android/Termux bionic build) — https://github.com/$REPO
# Auto-update stays off: the upstream release asset is a glibc binary and
# cannot run on Android.
export JCODE_NO_AUTO_UPDATE=1
exec "${LIBDIR}/jcode" "\$@"
LAUNCHER
chmod 755 "$BINDIR/jcode"

info "Installed: $("$BINDIR/jcode" --version)"
cat <<'NEXT'

Next steps
  1. Connect a model (OpenAI-compatible example, DeepSeek):
       printf '%s' "$DEEPSEEK_API_KEY" | jcode provider add deepseek \
         --base-url https://api.deepseek.com/v1 \
         --model deepseek-chat --api-key-stdin --set-default
  2. Run:
       jcode                     # interactive TUI
       jcode run "hello"         # one-shot
NEXT
