#!/data/data/com.termux/files/usr/bin/bash
# Build jcode natively for Android/Termux (aarch64, bionic) from upstream source.
#
# Why: upstream releases are glibc binaries. Android denies execve() of app-data
# files and termux-exec redirects every exec to /system/bin/linker64, which
# cannot drive a glibc loader — the loader dies with
#   "Could not find a PHDR: broken executable?"
# or a segfault. A native bionic build has none of that problem.
#
# Requirements: rustc, cargo, clang, cmake, make, git (pkg install rust clang cmake make git)
# Time: ~1-2 h on a phone, 3 jobs, roughly 6 GB of target/.
set -euo pipefail

UPSTREAM="https://github.com/1jehuang/jcode.git"
PIN="c7c2d52"                 # commit this patch set was verified against
SRC="${JCODE_SRC_DIR:-$HOME/jcode-src}"
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

info() { printf '\033[1;34m%s\033[0m\n' "$*"; }

if [ ! -d "$SRC/.git" ]; then
  info "Cloning $UPSTREAM -> $SRC"
  git clone "$UPSTREAM" "$SRC"
fi

cd "$SRC"
if ! git cat-file -e "$PIN^{commit}" 2>/dev/null; then
  git fetch origin "$PIN" || git fetch --unshallow
fi
git checkout "$PIN"

info "Applying Android/Termux patch"
git apply --index "$HERE/patches/0001-android-termux-support.patch" \
  || git apply --index --3way "$HERE/patches/0001-android-termux-support.patch"

info "Building (this takes a while)"
JCODE_PARALLEL_FRONTEND=0 CARGO_BUILD_JOBS="${CARGO_BUILD_JOBS:-3}" \
  cargo build --release --no-default-features --bin jcode

info "Installing"
LIBDIR="${PREFIX:-/data/data/com.termux/files/usr}/lib/jcode"
BINDIR="${PREFIX:-/data/data/com.termux/files/usr}/bin"
mkdir -p "$LIBDIR"
cp "$SRC/target/release/jcode" "$LIBDIR/jcode"
chmod 755 "$LIBDIR/jcode"
cat > "$BINDIR/jcode" <<LAUNCHER
#!/data/data/com.termux/files/usr/bin/bash
export JCODE_NO_AUTO_UPDATE=1
exec "${LIBDIR}/jcode" "\$@"
LAUNCHER
chmod 755 "$BINDIR/jcode"

info "Built: $("$BINDIR/jcode" --version)"
