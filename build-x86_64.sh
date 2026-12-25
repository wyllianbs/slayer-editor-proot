#!/bin/bash
# Rebuilds the two modified x86_64 files Slayer Editor ships, libproot.so and
# libproot_loader.so, from sources/proot-5.1.107.92.zip and
# patches/slayer-android8-x86_64.patch. No download: everything is in this repository.
#
# Usage: ./build-x86_64.sh [work dir]      (default: ./work; result in <work dir>/out)
# Needs: Linux x86_64, git, make, unzip, tar and the Android NDK 30.0.16248370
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
unzip -q "$HERE/sources/proot-5.1.107.92.zip"
mv proot-5.1.107.92 proot
tar xzf "$HERE/sources/talloc-2.4.3.tar.gz" talloc-2.4.3/talloc.h

# proot names its version after `git describe`: a tagged commit plus an uncommitted patch
# gives "v5.1.107.92-dirty", as in the file the app ships.
git -C proot init -q
git -C proot add -A
git -C proot -c user.name=build -c user.email=build@localhost -c commit.gpgsign=false commit -q -m "proot v5.1.107.92"
git -C proot -c tag.gpgsign=false tag v5.1.107.92
git -C proot apply "$HERE/patches/slayer-android8-x86_64.patch"

cd proot/src
env CFLAGS="-O2 -D_FORTIFY_SOURCE=2 -fstack-protector-strong -I$WORK/talloc-2.4.3 -DARG_MAX=131072" \
    LDFLAGS="-L$HERE/libs/x86_64 -landroid-shmem -Wl,-z,max-page-size=16384 -Wl,-z,relro -Wl,-z,now" \
    LOADER_CFLAGS="-fno-stack-protector -U_FORTIFY_SOURCE" \
    LOADER_LDFLAGS="-Wl,-z,max-page-size=16384" \
    make -j"$(nproc)" CC="$BIN/x86_64-linux-android26-clang" STRIP="$BIN/llvm-strip" \
        OBJCOPY="$BIN/llvm-objcopy" OBJDUMP="$BIN/llvm-objdump" \
        PROOT_UNBUNDLE_LOADER=/data/data/com.termux/files/usr/libexec/proot proot

"$BIN/llvm-strip" -o "$WORK/out/libproot.so" proot
"$BIN/llvm-strip" -o "$WORK/out/libproot_loader.so" loader/loader
cd "$WORK/out"
sha256sum libproot.so libproot_loader.so
if grep ' x86_64/libproot' "$HERE/BINARIES.sha256" | sed 's# x86_64/# #' | sha256sum --quiet -c 2>/dev/null; then
    echo "Identical to the files in the app."
else
    echo "Built, but not byte for byte the files in the app."
fi
