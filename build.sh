#!/bin/bash
# Rebuilds the modified files Slayer Editor ships, libproot.so and libproot_loader.so, for
# arm64-v8a and x86_64, from sources/proot-5.1.107.92.zip and patches/. No download:
# everything is in this repository.
#
# Usage: ./build.sh [work dir]      (default: ./work; result in <work dir>/out)
# Needs: Linux x86_64, git, make, readelf, unzip, tar and the Android NDK 30.0.16248370
#        (ANDROID_NDK, or ~/Android/Sdk/ndk/30.0.16248370).
set -euo pipefail

HERE=$(cd "$(dirname "$0")" && pwd)
WORK=${1:-$HERE/work}
NDK=${ANDROID_NDK:-$HOME/Android/Sdk/ndk/30.0.16248370}
BIN=$NDK/toolchains/llvm/prebuilt/linux-x86_64/bin
[ -x "$BIN/x86_64-linux-android26-clang" ] || { echo "Android NDK not found in $NDK (set ANDROID_NDK)" >&2; exit 1; }
[ ! -e "$WORK" ] || [ -z "$(ls -A "$WORK")" ] || { echo "$WORK is not empty" >&2; exit 1; }
(cd "$HERE" && sha256sum --quiet -c SHA256SUMS)

mkdir -p "$WORK/out" && WORK=$(cd "$WORK" && pwd) && cd "$WORK"
tar xzf "$HERE/sources/talloc-2.4.3.tar.gz" talloc-2.4.3/talloc.h

# build <ABI> <clang target>
build() {
    local abi=$1 target=$2 out=$WORK/out/$1 src=$WORK/$1
    mkdir "$out" "$src"
    unzip -q "$HERE/sources/proot-5.1.107.92.zip" -d "$src"
    src=$src/proot-5.1.107.92

    # proot names its version after `git describe`: a tagged commit plus an uncommitted
    # patch gives "v5.1.107.92-dirty", as in the file the app ships.
    git -C "$src" init -q
    git -C "$src" add -A
    git -C "$src" -c user.name=build -c user.email=build@localhost -c commit.gpgsign=false commit -q -m "proot v5.1.107.92"
    git -C "$src" -c tag.gpgsign=false tag v5.1.107.92

    git -C "$src" apply "$HERE/patches/slayer-uid32.patch"
    # arm64 only takes the #include that this NDK's compiler asks for.
    local only=(); [ "$abi" = x86_64 ] || only=(--include='src/extension/ashmem_memfd/*')
    git -C "$src" apply "${only[@]}" "$HERE/patches/slayer-android8-x86_64.patch"

    env CFLAGS="-O2 -D_FORTIFY_SOURCE=2 -fstack-protector-strong -I$WORK/talloc-2.4.3 -DARG_MAX=131072" \
        LDFLAGS="-L$HERE/libs/$abi -landroid-shmem -Wl,-z,max-page-size=16384 -Wl,-z,relro -Wl,-z,now" \
        LOADER_CFLAGS="-fno-stack-protector -U_FORTIFY_SOURCE" \
        LOADER_LDFLAGS="-Wl,-z,max-page-size=16384" \
        make -C "$src/src" -j"$(nproc)" CC="$BIN/$target-clang" STRIP="$BIN/llvm-strip" \
            OBJCOPY="$BIN/llvm-objcopy" OBJDUMP="$BIN/llvm-objdump" \
            PROOT_UNBUNDLE_LOADER=/data/data/com.termux/files/usr/libexec/proot proot

    "$BIN/llvm-strip" -o "$out/libproot.so" "$src/src/proot"
    "$BIN/llvm-strip" -o "$out/libproot_loader.so" "$src/src/loader/loader"
}

build x86_64 x86_64-linux-android26
build arm64-v8a aarch64-linux-android26

cd "$WORK/out"
sha256sum {arm64-v8a,x86_64}/{libproot,libproot_loader}.so
if grep '/libproot' "$HERE/BINARIES.sha256" | sha256sum --quiet -c 2>/dev/null; then
    echo "Identical to the files in the app."
else
    echo "Built, but not byte for byte the files in the app."
fi
