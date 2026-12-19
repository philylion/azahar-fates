# Azahar for Fire Emblem Fates

This unofficial fork reproduces a Windows x64 build used with **Fire Emblem Fates Special Edition (USA)**, title ID `0004000000179800`. It keeps Azahar 2126.1 as a workaround for a startup stall with RomFS mods and includes two upstream backports. The cause of the stall remains open in [Azahar issue #3030](https://github.com/azahar-emu/azahar/issues/3030).

**Build branch `fates-2126.1`.** The `master` branch is an unmodified upstream snapshot. Bring your own game and any mods you use.

## Download for Windows x64

[**Download the Windows ZIP**](https://github.com/philylion/azahar-fates/releases/download/fates-2126.1-r1/Azahar-Fates-2126.1-Windows-x64.zip) · [Release notes, source and checksums](https://github.com/philylion/azahar-fates/releases/tag/fates-2126.1-r1) · [Build it yourself](#build-on-windows-x64)

Extract the complete ZIP. Keep the DLLs, plugins, `scripting` and `qt.conf` beside `azahar.exe`. For a fresh portable setup, create an empty `user` folder beside the executable before you start it.

If your HD pack already has an `Azahar\user` folder, copy the extracted program files into that **Azahar** folder. Keep the existing **user** folder. Back up your saves with the emulator closed before changing builds. Follow the pack's instructions to prepare its mods.

The download is the original 2126.1 build with the two backports described below. Its ten patched source files match this fork. A build from Git embeds a revision identifier and has a different checksum. See [BUILD-WINDOWS.txt](https://github.com/philylion/azahar-fates/releases/download/fates-2126.1-r1/BUILD-WINDOWS.txt) for instructions pinned to the release.

Windows ZIP SHA-256

```text
8c5244cc778a9c6535622577bf64e43730e1586ecd95274e4c38463c3fa041dc
```

## Build on Windows x64

Install [Git for Windows](https://gitforwindows.org/), [Python 3](https://www.python.org/downloads/windows/) with `python.exe` on PATH, and [PowerShell 7](https://learn.microsoft.com/powershell/scripting/install/installing-powershell-on-windows). In **Visual Studio 2022** or **Build Tools 2022**, install **Desktop development with C++** with these components.

* MSVC v143 x64/x86 build tools
* Windows 10 or 11 SDK
* C++ CMake tools for Windows, including Ninja

Open PowerShell in a short writable path, such as `C:\dev`. Clone with submodules so Git fetches the pinned dependencies. GitHub's **Download ZIP** omits them.

```powershell
git clone -c core.autocrlf=false --branch fates-2126.1 --recurse-submodules --shallow-submodules https://github.com/philylion/azahar-fates.git
cd azahar-fates
pwsh -NoProfile -File .\build-windows.ps1
```

The [build script](build-windows.ps1) locates Visual Studio 2022, runs CMake and builds the Release bundle with Ninja. The first build needs internet access for Qt 6.10.3 and other dependencies. Both OpenGL and Vulkan are enabled. Use `-Jobs 2` to reduce memory use or `-QtRoot C:\Qt\6.10.3\msvc2022_64` to use an existing Qt installation with Multimedia, SVG and Linguist tools.

1. Copy **all of `build-fates\bundle`** to a separate folder. Keep the DLLs, plugins and `qt.conf` beside the executable.
2. For an isolated profile, create an empty `user` folder next to `azahar.exe` before launching. Back up your saves before testing. Use copies when comparing versions.
3. Run `azahar.exe` from that folder. Git builds display a commit identifier. The built-in update checker points to upstream releases. To stay on this branch, update the checkout and rebuild.

If dependencies are missing, run `git submodule update --init --recursive` in the checkout. After pulling updates, run the same command before rebuilding. The tested toolchain uses MSVC 14.44, Windows SDK 10.0.26100.0, CMake 3.31 and Ninja 1.12.

## What changed

| Source | Scope |
| --- | --- |
| [Azahar 2126.1](https://github.com/azahar-emu/azahar/releases/tag/2126.1) | Base revision `26e608f6f`, including its original mod-loading behavior. |
| [#2648](https://github.com/azahar-emu/azahar/commit/f2a1487497382bc94283b8467e5d592eaa9a6f58) by PabloMK7 | All nine files from the 2126.2 fix for [GHSA-h74v-5mw8-qg8r](https://github.com/azahar-emu/azahar/security/advisories/GHSA-h74v-5mw8-qg8r). Later upstream fixes are outside this backport. |
| [#2688](https://github.com/azahar-emu/azahar/pull/2688) by nal532 | Only [`ValidateSurface`](src/video_core/rasterizer_cache/rasterizer_cache.h#L965-L1045). It reacquires surface references after a synchronous custom upload can grow the cache. The asynchronous callback and other cache changes are excluded. |

### Two separate symptoms

* **Startup stall on 2127.1.1.** In [#3030](https://github.com/azahar-emu/azahar/issues/3030), the game progressed with no `romfs` folder and stalled with an empty one. Both runs had HD textures and `code.ips` enabled. A clean-install test is still needed to isolate their effects. The stalled runs were stopped manually.
* **Intermittent My Castle exit on 2126.1.** The graphics backport targets this separate problem. In a small local comparison using the same Conquest save, unmodified 2126.1 reached Inventory in 10 of 12 launches and the graphics-only build in 12 of 12. Those results predate the combined build. Start with standard texture loading and leave asynchronous loading and preloading off to match that test.

The [2127.1.1 release](https://github.com/azahar-emu/azahar/releases/tag/2127.1.1) already contains the [same validation function](https://github.com/azahar-emu/azahar/blob/2127.1.1/src/video_core/rasterizer_cache/rasterizer_cache.h#L1006-L1086). The LayeredFS and RomFS reader implementations and headers differ only in license comments. Both [this branch](src/core/file_sys/ncch_container.cpp#L643-L650) and [2127.1.1](https://github.com/azahar-emu/azahar/blob/2127.1.1/src/core/file_sys/ncch_container.cpp#L669-L676) select LayeredFS when the directory exists. Other changes include ROM bundle support and loader updates. The comparison alone cannot tell us which change caused the stall.

### Inspect the source

The second backport, `43ee25905`, is the exact emulator source snapshot before the fork's build script and documentation. To compare the ten changed files with the original base or review the differences from stable, run these commands from this clone.

```powershell
git fetch https://github.com/azahar-emu/azahar.git tag 2126.1 tag 2127.1.1
git diff --stat 2126.1 43ee25905
git diff 2127.1.1 43ee25905 -- src/core/file_sys src/core/loader src/video_core/rasterizer_cache
```

## Credits and license

Credit goes to the Citra and Azahar contributors and the upstream patch authors. See the [original README](README-upstream.md), [license](license.txt) and individual file notices. Additional attribution for [`thread_queue_list.h`](src/common/thread_queue_list.h) follows [upstream #2632](https://github.com/azahar-emu/azahar/commit/2a2add667078137ed86473b3dc4dc36b544925a3).

> Copyright 2014 PPSSPP Project
>
> Licensed under GPLv2 or any later version

OpenAI Codex assisted with reconstructing the two existing backports, the build script, comparison and documentation.
