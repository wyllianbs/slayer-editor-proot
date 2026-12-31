# PRoot in Slayer Editor: source code

[Slayer Editor](https://play.google.com/store/apps/details?id=com.slayereditor.app) is an Android
app that runs Debian without root. It does that with **PRoot**, a separate program the app starts,
and ships it with two libraries PRoot needs. This repository is the complete source code of those
files, as their licenses require. The app itself is not here.

*Em português: aqui está o código-fonte completo do PRoot e das duas bibliotecas distribuídas com o
Slayer Editor, com os patches e o script de compilação.*

## What the app ships

When one of these files changes, this repository changes with it. Their SHA-256 sums are in
[`BINARIES.sha256`](BINARIES.sha256).

| Slayer Editor | Source |
|---|---|
| 4.0.5 to 5.0.1 | tag [`app-5.0.1`](https://github.com/wyllianbs/slayer-editor-proot/tree/app-5.0.1) |
| 5.0.2 | tag [`app-5.0.2`](https://github.com/wyllianbs/slayer-editor-proot/tree/app-5.0.2) |
| 5.0.3 | tag [`app-5.0.3`](https://github.com/wyllianbs/slayer-editor-proot/tree/app-5.0.3) |
| after 5.0.3 | this branch, if these files changed; otherwise the latest tag |

| File in the app | Component | License | arm64-v8a | x86_64 |
|---|---|---|---|---|
| `libproot.so` | PRoot 5.1.107.106-8-g38186ea | GPL-2.0-or-later | built by this repository | **modified**, built by this repository |
| `libproot_loader.so` | PRoot 5.1.107.106-8-g38186ea | GPL-2.0-or-later | built by this repository | built by this repository |
| `libtalloc.so` | talloc 2.4.3 | LGPL-3.0-or-later | Termux package, unmodified | Termux package, unmodified |
| `libandroid-shmem.so` | libandroid-shmem 0.7 | BSD-3-Clause | Termux package, unmodified | Termux package, unmodified |

Only the file names were changed: Android lets an app run only native files named `lib*.so`.

## What was modified

**`patches/slayer-android8-x86_64.patch`**, by Wyllian Bezerra da Silva, 2026-11-29, adapted to this
PRoot on 2026-12-30. It changes only the x86_64 build and is under the same license as PRoot
(GPL-2.0-or-later). The arm64 build is Termux's code, unmodified.

Android's seccomp filter for apps on x86_64 allows only the system calls its own C library uses.
Debian's glibc still makes older ones, and PRoot answered them with `ENOSYS`: on Android 8, `apt`
failed with `realpath (38: Function not implemented)`. The patch makes PRoot restart each of these
as its modern equivalent: `readlink`, `creat`, `mknod`, `epoll_create`, `inotify_init`, `eventfd`,
`signalfd`, `alarm` and `futimesat`.

Up to 5.0.2 the app also carried `slayer-uid32.patch`, for devices with more than one user. It was
[termux/proot commit c1cd48d](https://github.com/termux/proot/commit/c1cd48d5b93166ce79098bd38256dda994653b6c),
by Simon Schubert, which this PRoot already contains.

Termux builds PRoot with `PROOT_WITH_LIBANDROID_SHMEM`, which only adds to the `--sysvipc` option;
the app does not use that option, so this build leaves it out.

## Contents

| Path | What it is |
|---|---|
| `sources/proot-5.1.107.106-8-g38186ea.zip` | PRoot, commit `38186ea7fbdd3b2dafdac8c60d441b4933694109` of [termux/proot](https://github.com/termux/proot) (2026-12-30, eight commits after tag `v5.1.107.106`; later released by Termux as tag `v5.1.107.107`) |
| `sources/talloc-2.4.3.tar.gz` | talloc, from [samba.org](https://www.samba.org/ftp/talloc/) |
| `sources/libandroid-shmem-0.7.tar.gz` | tag `v0.7` of [termux/libandroid-shmem](https://github.com/termux/libandroid-shmem) |
| `patches/` | the changes to PRoot |
| `build.sh` | builds the PRoot files, for both architectures |
| `termux-recipes/` | Termux's build scripts for the unmodified files (and for PRoot, for reference), from [termux-packages](https://github.com/termux/termux-packages): commits `08b49b3ce0` (proot), `fbc049451e` (libtalloc) and `b25e257208` (libandroid-shmem) |
| `libs/` | the two libraries PRoot is linked with, for each architecture |
| `COPYING`, `licenses/` | license texts |

## Building

**PRoot** (Linux x86_64, `git`, `make`, `readelf`, `unzip` and Android NDK 30.0.16248370):

```bash
ANDROID_NDK=/path/to/ndk/30.0.16248370 ./build.sh
```

The result is in `work/out/`. On 2026-12-30 it was byte for byte the files in the app; the script
says whether yours is too.

**Unmodified files**: clone termux-packages at the commit above and run, for example,
`./scripts/run-docker.sh ./build-package.sh -a aarch64 libtalloc`. This was not run here.

To use your own build, replace the file in `lib/<abi>/` of the APK and sign it again.

## No warranty

These programs come with no warranty, as their licenses say.
