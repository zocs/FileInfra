#!/bin/bash
# build_dufs.sh - Compile dufs from source for a given platform
# Usage: bash scripts/build_dufs.sh <platform>
#   platform: android-arm64 | android-arm | android-x86_64 | linux-x86_64 | linux-arm64 | windows-x86_64 | macos-arm64 | macos-x86_64 | ios-arm64
#
# Builds a shared library on desktop/Android and a static library on iOS.
# All variants expose dufs_start / dufs_stop / dufs_is_running for Dart FFI.
set -euo pipefail

DUFS_VERSION="8e8cce6a260a86748e6066352eba8face004155e"
DUFS_REPO="https://github.com/zocs/dufs.git"
PLATFORM=${1:?Usage: $0 <platform>}

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# 确保 $RUST_TARGET 已安装。原来各处写的是
#   command -v rustup >/dev/null 2>&1 && rustup target add "$RUST_TARGET"
# ——rustup 不在 PATH（发行版自包的 rust）时会被静默跳过，然后在 cargo 深处
# 炸出「can't find crate for `core`」，报错完全指不到根因（本地实测踩过）。
ensure_rust_target() {
  local sysroot
  sysroot=$(rustc --print sysroot)
  if [ -d "$sysroot/lib/rustlib/$RUST_TARGET/lib" ]; then
    return
  fi
  command -v rustup >/dev/null 2>&1 && rustup target add "$RUST_TARGET"
  sysroot=$(rustc --print sysroot)
  if [ ! -d "$sysroot/lib/rustlib/$RUST_TARGET/lib" ]; then
    echo "ERROR: Rust target '$RUST_TARGET' is not installed." >&2
    echo "       rustc sysroot: $sysroot" >&2
    if command -v rustup >/dev/null 2>&1; then
      echo "       Fix: rustup target add $RUST_TARGET" >&2
    else
      echo "       rustup is not on PATH: install rustup (https://rustup.rs), or" >&2
      echo "       your distro's rust-std package for $RUST_TARGET." >&2
    fi
    exit 1
  fi
}
PROJECT_DIR="$(dirname "$SCRIPT_DIR")"
OUTPUT_DIR="${PROJECT_DIR}/assets/dufs"

mkdir -p "$OUTPUT_DIR"

# Ensure Rust is available
if ! command -v cargo &> /dev/null; then
  echo "Installing Rust..."
  curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
  source "$HOME/.cargo/env"
fi

# Fetch the literal source pin: either a release tag or a full commit SHA.
# TMPDIR keeps isolated builds/tests out of the shared default cache.
DUFS_SRC="${TMPDIR:-/tmp}/dufs-src-${DUFS_VERSION}"
DUFS_PINNED_SHA=""
if [[ "$DUFS_VERSION" =~ ^[0-9a-fA-F]{40}$ ]]; then
  DUFS_PINNED_SHA="$(printf '%s' "$DUFS_VERSION" | tr '[:upper:]' '[:lower:]')"
fi

refresh_dufs_checkout() {
  # A restored cache may still point at a different fork or an old URL.
  git -C "$DUFS_SRC" remote set-url origin "$DUFS_REPO" || return 1
  if [ -n "$DUFS_PINNED_SHA" ]; then
    # An exact commit is immutable. Fetch only when its object is missing;
    # tags below still refresh because a fork can move a tag.
    if ! git -C "$DUFS_SRC" cat-file -e "$DUFS_PINNED_SHA^{commit}" 2>/dev/null; then
      git -C "$DUFS_SRC" fetch --depth 1 --force origin "$DUFS_PINNED_SHA" || return 1
      if [ "$(git -C "$DUFS_SRC" rev-parse 'FETCH_HEAD^{commit}')" != "$DUFS_PINNED_SHA" ]; then
        echo "ERROR: fetched dufs commit does not match ${DUFS_PINNED_SHA}" >&2
        return 1
      fi
    fi
    git -C "$DUFS_SRC" checkout --detach --force "$DUFS_PINNED_SHA" || return 1
  else
    # Forced refspec refresh preserves support for a fork re-tagging a release.
    git -C "$DUFS_SRC" fetch --depth 1 --force origin \
      "refs/tags/${DUFS_VERSION}:refs/tags/${DUFS_VERSION}" || return 1
    git -C "$DUFS_SRC" checkout --detach --force "refs/tags/${DUFS_VERSION}^{commit}" || return 1
  fi
  # Remove untracked source/configuration left by previous FFI/platform builds.
  # Keep ignored Cargo target artifacts available for incremental compilation.
  git -C "$DUFS_SRC" clean -fd || return 1
}

create_dufs_checkout() {
  git init --quiet "$DUFS_SRC"
  git -C "$DUFS_SRC" remote add origin "$DUFS_REPO"
  refresh_dufs_checkout
}

# Reuse a cached checkout only if it's a complete clone of the pinned ref. A
# partial tree from an interrupted run (or a corrupt one) must be re-cloned,
# otherwise it gets silently reused and the build fails in confusing ways.
DUFS_FFI_DIR="${SCRIPT_DIR}/dufs-ffi"
DUFS_SHIM_UNCHANGED=0
if cmp -s "${DUFS_FFI_DIR}/lib.rs" "${DUFS_SRC}/src/lib.rs"; then
  DUFS_SHIM_UNCHANGED=1
fi
if [ -d "$DUFS_SRC/.git" ] \
   && git -C "$DUFS_SRC" rev-parse --verify -q HEAD >/dev/null 2>&1 \
   && [ -f "$DUFS_SRC/Cargo.toml" ]; then
  echo "Refreshing cached dufs checkout to $DUFS_VERSION: $DUFS_SRC"
  if ! refresh_dufs_checkout; then
    rm -rf "$DUFS_SRC"
    create_dufs_checkout
  fi
else
  rm -rf "$DUFS_SRC"
  create_dufs_checkout
fi

# Apply FileInfra's FFI modifications (lib.rs + Cargo.toml [lib] section)
if [ -d "$DUFS_FFI_DIR" ]; then
  echo "Applying FFI modifications..."
  if [ "$DUFS_SHIM_UNCHANGED" = 1 ]; then
    cp -p "${DUFS_FFI_DIR}/lib.rs" "${DUFS_SRC}/src/lib.rs"
  else
    # Changed content needs a fresh timestamp even if the source was restored
    # from an older checkout; otherwise Cargo may retain a stale binary.
    cp "${DUFS_FFI_DIR}/lib.rs" "${DUFS_SRC}/src/lib.rs"
  fi
  # Ensure Cargo.toml has [lib] section (BSD/GNU sed compatible)
  if ! grep -q '^\[lib\]' "${DUFS_SRC}/Cargo.toml"; then
    TMPFILE="${DUFS_SRC}/Cargo.toml.tmp"
    printf '%s\n\n%s\n' '[lib]
name = "dufs"
crate-type = ["cdylib", "rlib"]' "$(cat "${DUFS_SRC}/Cargo.toml")" > "$TMPFILE"
    mv "$TMPFILE" "${DUFS_SRC}/Cargo.toml"
  fi
fi

cd "$DUFS_SRC"

# Resolve outputs exactly as Cargo does, including relative custom paths.
DUFS_TARGET_DIR="${CARGO_TARGET_DIR:-$DUFS_SRC/target}"
case "$DUFS_TARGET_DIR" in
  /*) ;;
  *) DUFS_TARGET_DIR="$DUFS_SRC/$DUFS_TARGET_DIR" ;;
esac
export CARGO_TARGET_DIR="$DUFS_TARGET_DIR"

if command -v rustup >/dev/null 2>&1; then
  rustup show active-toolchain >/dev/null 2>&1 || rustup default stable
fi

case "$PLATFORM" in
  android-arm64|android-arm|android-x86_64)
    # 三个 ABI 共用同一套交叉编译配置。Flutter 的 `flutter build apk` 默认出
    # universal APK（armeabi-v7a + arm64-v8a + x86_64），只编 arm64 的话另外
    # 两个 ABI 的 libdufs.so 是缺的：应用装得上、界面也跑，但一点启动就报
    # 「dufs 服务组件缺失」。32 位老设备（Kirin 65x 这类只跑 32 位用户空间
    # 的华为平板）和 x86_64 模拟器都踩这条。
    case "$PLATFORM" in
      android-arm64)
        RUST_TARGET="aarch64-linux-android"; ABI_DIR="arm64-v8a"
        CLANG_PREFIX="aarch64-linux-android" ;;
      android-arm)
        RUST_TARGET="armv7-linux-androideabi"; ABI_DIR="armeabi-v7a"
        CLANG_PREFIX="armv7a-linux-androideabi" ;;
      android-x86_64)
        RUST_TARGET="x86_64-linux-android"; ABI_DIR="x86_64"
        CLANG_PREFIX="x86_64-linux-android" ;;
    esac

    ensure_rust_target

    if [ -n "${ANDROID_NDK_HOME:-}" ]; then
      NDK="$ANDROID_NDK_HOME"
    elif [ -n "${ANDROID_HOME:-}" ]; then
      NDK=$(find "$ANDROID_HOME/ndk" -maxdepth 1 -type d | sort -V | tail -1)
    else
      echo "ERROR: ANDROID_NDK_HOME or ANDROID_HOME must be set"
      exit 1
    fi

    TOOLCHAIN="${NDK}/toolchains/llvm/prebuilt"
    case "$(uname -s)" in
      Linux*)  HOST_TAG="linux-x86_64" ;;
      Darwin*) HOST_TAG="darwin-x86_64" ;;
      *)       echo "Unsupported host"; exit 1 ;;
    esac
    # IMPORTANT: link against a low API level (matches AndroidManifest minSdk=24).
    # If we let `sort -V | tail -1` pick the highest clang wrapper (e.g. API 35 in
    # NDK r27), lld emits DT_RELR packed relocations — the Android dynamic linker
    # only understands those from API 30+. On older devices (tested API 26) the
    # linker logs "unused DT entry: type 0x6fffe000/01/03" then the binary
    # segfaults at SEGV_MAPERR on its first PLT call. Pinning to API 24 keeps lld
    # on the legacy relocation format that works everywhere from minSdk up.
    ANDROID_API="${ANDROID_API:-24}"
    LINKER="${TOOLCHAIN}/${HOST_TAG}/bin/${CLANG_PREFIX}${ANDROID_API}-clang"
    if [ ! -x "$LINKER" ]; then
      echo "ERROR: Missing ${LINKER}. Available ${CLANG_PREFIX} clang wrappers:"
      ls "${TOOLCHAIN}/${HOST_TAG}/bin/" 2>/dev/null | grep "${CLANG_PREFIX}.*-clang$" | head -20
      exit 1
    fi

    mkdir -p .cargo
    cat > .cargo/config.toml << EOF
[target.${RUST_TARGET}]
linker = "${LINKER}"
# Three belt-and-suspenders linker flags for Android compat with NDK r28+:
# 1. --pack-dyn-relocs=none: forbid DT_RELR packed relocations (only API 30+
#    linkers understand them; older devices crash SEGV_MAPERR on first PLT
#    call).
# 2/3. -z max-page-size=0x1000 + -z common-page-size=0x1000: force 4KB page
#    alignment. NDK r28 changed the default to 16KB (0x4000) for Android 15+
#    page-size readiness; on devices < API 35 a 16KB-aligned binary loads via
#    a compat path but networking syscalls misbehave (process stays alive but
#    never bind()s a port) — observed as "dufs did not start listening on
#    port N" with empty stderr.
rustflags = [
  "-C", "link-arg=-Wl,--pack-dyn-relocs=none",
  "-C", "link-arg=-Wl,-z,max-page-size=0x1000",
  "-C", "link-arg=-Wl,-z,common-page-size=0x1000",
]
EOF

    export CC="${LINKER}"
    export AR="${TOOLCHAIN}/${HOST_TAG}/bin/llvm-ar"
    export RANLIB="${TOOLCHAIN}/${HOST_TAG}/bin/llvm-ranlib"

    cargo build --locked --release --target "$RUST_TARGET"

    LIB_OUTPUT="${PROJECT_DIR}/android/app/src/main/jniLibs/${ABI_DIR}/libdufs.so"
    mkdir -p "$(dirname "$LIB_OUTPUT")"
    cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/dufs" "$LIB_OUTPUT"
    echo "Built: $LIB_OUTPUT ($(du -h "$LIB_OUTPUT" | cut -f1))"
    ;;

  linux-x86_64)
    RUST_TARGET="x86_64-unknown-linux-gnu"

    ensure_rust_target
    # 老 glibc 兼容构建（compat）禁用默认 tls feature：tls 拉 rustls →
    # aws-lc-sys（C++ 编译），它的构建 flag -Wno-deprecated-literal-operator
    # 是 GCC 专属，旧 clang 不认。FileInfra 从不传 --tls-cert/--tls-key，
    # 纯 HTTP 用不到 tls，去掉后还能省下几百 KB。iOS 分支早已这么做。
    if [ "${DUFS_NO_DEFAULT_FEATURES:-0}" = "1" ]; then
      cargo build --locked --lib --release --no-default-features --target "$RUST_TARGET"
    else
      cargo build --locked --lib --release --target "$RUST_TARGET"
    fi

    cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/libdufs.so" "${OUTPUT_DIR}/libdufs-linux-x86_64.so"
    echo "Built: ${OUTPUT_DIR}/libdufs-linux-x86_64.so ($(du -h "${OUTPUT_DIR}/libdufs-linux-x86_64.so" | cut -f1))"
    ;;

  linux-arm64)
    RUST_TARGET="aarch64-unknown-linux-gnu"

    ensure_rust_target
    sudo apt-get update && sudo apt-get install -y gcc-aarch64-linux-gnu

    mkdir -p .cargo
    cat > .cargo/config.toml << EOF
[target.aarch64-unknown-linux-gnu]
linker = "aarch64-linux-gnu-gcc"
EOF

    export CC="aarch64-linux-gnu-gcc"
    cargo build --locked --lib --release --target "$RUST_TARGET"

    cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/libdufs.so" "${OUTPUT_DIR}/libdufs-linux-aarch64.so"
    echo "Built: ${OUTPUT_DIR}/libdufs-linux-aarch64.so ($(du -h "${OUTPUT_DIR}/libdufs-linux-aarch64.so" | cut -f1))"
    ;;

  windows-x86_64)
    mkdir -p .cargo
    if [ "$(uname -s | cut -c1-6)" = "MINGW" ] || [ "$(uname -s | cut -c1-5)" = "MSYS" ]; then
      # Native Windows build (CI runs on windows-latest)
      RUST_TARGET="x86_64-pc-windows-msvc"
      cargo build --locked --lib --release --target "$RUST_TARGET"
      cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/dufs.dll" "${OUTPUT_DIR}/dufs-windows-x86_64.dll"
    else
      # Cross-compile from Linux
      RUST_TARGET="x86_64-pc-windows-gnu"
      ensure_rust_target
      sudo apt-get update && sudo apt-get install -y gcc-mingw-w64-x86-64
      cat > .cargo/config.toml <<XEOF
[target.x86_64-pc-windows-gnu]
linker = "x86_64-w64-mingw32-gcc"
XEOF
      export CC="x86_64-w64-mingw32-gcc"
      cargo build --locked --lib --release --target "$RUST_TARGET"
      cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/dufs.dll" "${OUTPUT_DIR}/dufs-windows-x86_64.dll"
    fi
    echo "Built: ${OUTPUT_DIR}/dufs-windows-x86_64.dll"
    ;;

  macos-arm64)
    RUST_TARGET="aarch64-apple-darwin"

    ensure_rust_target
    cargo build --locked --lib --release --target "$RUST_TARGET"

    cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/libdufs.dylib" "${OUTPUT_DIR}/libdufs-macos-arm64.dylib"
    echo "Built: ${OUTPUT_DIR}/libdufs-macos-arm64.dylib ($(du -h "${OUTPUT_DIR}/libdufs-macos-arm64.dylib" | cut -f1))"
    ;;

  macos-x86_64)
    RUST_TARGET="x86_64-apple-darwin"

    ensure_rust_target
    cargo build --locked --lib --release --target "$RUST_TARGET"

    cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/libdufs.dylib" "${OUTPUT_DIR}/libdufs-macos-x86_64.dylib"
    echo "Built: ${OUTPUT_DIR}/libdufs-macos-x86_64.dylib ($(du -h "${OUTPUT_DIR}/libdufs-macos-x86_64.dylib" | cut -f1))"
    ;;

  ios-arm64|ios-simulator-arm64|ios-simulator-x86_64)
    # iOS apps cannot spawn a bundled server executable. Link the C ABI
    # into Runner instead; device and simulator libraries are distinct.
    case "$PLATFORM" in
      ios-arm64)
        RUST_TARGET="aarch64-apple-ios"; IOS_ARCH="arm64"
        IOS_SDK="iphoneos"; IOS_VARIANT="device" ;;
      ios-simulator-arm64)
        RUST_TARGET="aarch64-apple-ios-sim"; IOS_ARCH="arm64"
        IOS_SDK="iphonesimulator"; IOS_VARIANT="simulator" ;;
      ios-simulator-x86_64)
        RUST_TARGET="x86_64-apple-ios"; IOS_ARCH="x86_64"
        IOS_SDK="iphonesimulator"; IOS_VARIANT="simulator" ;;
    esac
    ensure_rust_target
    export IPHONEOS_DEPLOYMENT_TARGET=15.0
    export SDKROOT="$(xcrun --sdk "$IOS_SDK" --show-sdk-path)"
    # Only the library target overrides crate-type; dependency builds and
    # the literal source/lockfile pin remain unchanged. FileInfra uses HTTP.
    cargo rustc --locked --lib --release --no-default-features \
      --target "$RUST_TARGET" --crate-type staticlib
    NATIVE_DIR="${PROJECT_DIR}/ios/Native/${IOS_VARIANT}"
    mkdir -p "$NATIVE_DIR"
    cp "${DUFS_TARGET_DIR}/${RUST_TARGET}/release/libdufs.a" "${NATIVE_DIR}/libdufs-${IOS_ARCH}.a"
    echo "Built: ${NATIVE_DIR}/libdufs-${IOS_ARCH}.a"
    ;;

  *)
    echo "Unknown platform: $PLATFORM"
    echo "Supported: android-arm64, android-arm, android-x86_64, linux-x86_64, linux-arm64, windows-x86_64, macos-arm64, macos-x86_64, ios-arm64, ios-simulator-arm64, ios-simulator-x86_64"
    exit 1
    ;;
esac
