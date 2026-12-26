# PRoot in Slayer Editor: source code

[Slayer Editor](https://play.google.com/store/apps/details?id=com.slayereditor.app) is an Android
app that runs Debian without root. It does that with **PRoot**, a separate program the app starts,
and ships it with two libraries PRoot needs. This repository is the complete source code of those
files, as their licenses require. The app itself is not here.

*Em português: aqui está o código-fonte completo do PRoot e das duas bibliotecas distribuídas com o
Slayer Editor, com o patch e o script de compilação.*

## What the app ships

Slayer Editor has shipped the same files since 4.0.5; when one of them changes, this repository
changes with it. Their SHA-256 sums are in [`BINARIES.sha256`](BINARIES.sha256).

| File in the app | Component | License | arm64-v8a | x86_64 |
|---|---|---|---|---|
| `libproot.so` | PRoot 5.1.107.92 | GPL-2.0-or-later | Termux package, unmodified | **modified**, built by this repository |
| `libproot_loader.so` | PRoot 5.1.107.92 | GPL-2.0-or-later | Termux package, unmodified | built by this repository |
| `libtalloc.so` | talloc 2.4.3 | LGPL-3.0-or-later | Termux package, unmodified | Termux package, unmodified |
| `libandroid-shmem.so` | libandroid-shmem 0.7 | BSD-3-Clause | Termux package, unmodified | Termux package, unmodified |

Only the file names were changed: Android lets an app run only native files named `lib*.so`.

## What was modified

`patches/slayer-android8-x86_64.patch`, by Wyllian Bezerra da Silva, 2026-11-29, under the same
license as PRoot (GPL-2.0-or-later). It changes only the x86_64 build.

Android's seccomp filter for apps on x86_64 allows only the system calls its own C library uses.
Debian's glibc still makes older ones, and PRoot answered them with `ENOSYS`: on Android 8, `apt`
failed with `realpath (38: Function not implemented)`. The patch makes PRoot restart each of these
as its modern equivalent: `readlink`, `creat`, `mknod`, `epoll_create`, `inotify_init`, `eventfd`,
`signalfd`, `alarm` and `futimesat`. It also adds a missing `#include`.

## Contents

| Path | What it is |
|---|---|
| `sources/proot-5.1.107.92.zip` | PRoot, tag `v5.1.107.92` of [termux/proot](https://github.com/termux/proot) (commit `7266fb3e8516535682f5a9c8f3a7e70f6506eddb`) |
| `sources/talloc-2.4.3.tar.gz` | talloc, from [samba.org](https://www.samba.org/ftp/talloc/) |
| `sources/libandroid-shmem-0.7.tar.gz` | tag `v0.7` of [termux/libandroid-shmem](https://github.com/termux/libandroid-shmem) |
| `patches/` | the change to PRoot |
| `build-x86_64.sh` | builds the two x86_64 files |
| `termux-recipes/` | Termux's build scripts for the unmodified files, from [termux-packages](https://github.com/termux/termux-packages): commits `08b49b3ce0` (proot), `fbc049451e` (libtalloc) and `b25e257208` (libandroid-shmem) |
| `libs/x86_64/` | the two libraries PRoot is linked with |
| `COPYING`, `licenses/` | license texts |

## Building

**Modified x86_64 files** (Linux x86_64, `git`, `make`, `unzip` and Android NDK 30.0.16248370):

```bash
ANDROID_NDK=/path/to/ndk/30.0.16248370 ./build-x86_64.sh
```

The result is in `work/out/`. On 2026-12-24 it was byte for byte the files in the app; the script
says whether yours is too.

**Unmodified files**: clone termux-packages at the commit above and run, for example,
`./scripts/run-docker.sh ./build-package.sh -a aarch64 proot`. This was not run here.

To use your own build, replace the file in `lib/<abi>/` of the APK and sign it again.

## No warranty

These programs come with no warranty, as their licenses say.
