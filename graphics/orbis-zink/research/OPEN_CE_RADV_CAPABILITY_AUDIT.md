# OpenCE RADV, Zink, and VideoOut capability audit

**Audit mode:** read-only source research. No graphics source, toolchain, game, runtime, workflow, or PS4 files were changed; no Mesa build or device test was run.

## 1. Source identity and reproducibility

- [IMPLEMENTED_IN_SOURCE] OpenCE-PS4 source inspected at immutable commit `dcf1b836085829999a004afef86bb3c45d361642`: [repository revision](https://github.com/iHaiDeeZ/OpenCE-PS4/tree/dcf1b836085829999a004afef86bb3c45d361642).
- [IMPLEMENTED_IN_SOURCE] At that commit, `scripts/build-mesa.sh:8-24` defaults `SSBU_MESA=$HOME/ssbu-build/src/mesa`, clones that local repository, checks out `origin/ps4`, tags the result `opence-base`, then applies `patches/mesa-opence.patch` with `git am`. The script does not record the remote URL or the checked-out SHA. See [build-mesa.sh lines 8–24](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L8-L24).
- [IMPLEMENTED_IN_SOURCE] The OpenCE patch file at the same commit has four patch commits, in order: `5d59d4c59cb7260ff29ce9b1e8cae5c406f7ce01`, `3934b61b3f3b23a2cfc559e45edfa79dc788c22c`, `aa5e2692fac5d4c4d13769889606d7c2552ddac8`, `e449b0ce7a76513544a6eb5dc5cbe09e1ed541b7`. The downloaded upstream patch SHA-256 is `eee1620eb04e6aa675861f5515cc7816c5b85a11b016bbd267a1b5fc51d09e56`.
- [IMPLEMENTED_IN_SOURCE] The pinned OpenCE patch adds the PS4 Gallium frontend, Zink loader hook/headless Kopper integration, and PS4-specific Mesa adjustments. Patch header/files are at [mesa-opence.patch lines 0–19](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L0-L19).
- [UNKNOWN] The exact Mesa repository URL, historical `origin/ps4` object ID, and branch availability at the time of the OpenCE build are not recoverable from this OpenCE revision's scripts alone.
- [IMPLEMENTED_IN_SOURCE] Current SSBU `scripts/build-mesa.sh` pins Mesa base `7d010de97ed0e5d3b02e0d7c6bf0c829298490c9` and applies its own patch, but no evidence ties that base to OpenCE's historical `origin/ps4` checkout. It is explicitly not selected as a substitute.
- [UNKNOWN] Mesa compatibility of the OpenCE patch series and Orbisboid compatibility overlay against that SSBU base is untested. No exact patch application was attempted because the OpenCE base remains unidentified.
- [IMPLEMENTED_IN_SOURCE] The source lock is therefore intentionally incomplete: [opence-source-lock.json](../opence-source-lock.json). It records verified hashes and unresolved values instead of inventing a lock.

## 2. What OpenCE source actually provides

- [IMPLEMENTED_IN_SOURCE] `patches/mesa-opence.patch` adds `src/gallium/frontends/ps4/ps4_gl.c/.h`, a `ps4-gl` Meson option, frontend context/window/swap functions, a Zink Vulkan entry-point hook, and `KOPPER_HEADLESS` integration.
- [IMPLEMENTED_IN_SOURCE] In `ps4_gl.c::ps4gl_create_window`, the patch creates a headless Vulkan surface descriptor and a Gallium drawable. It configures back-buffer presentation metadata; actual PS4 presentation is delegated to OpenCE's WSI. See [patch lines 373–417](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L373-L417).
- [IMPLEMENTED_IN_SOURCE] `ps4gl_get_proc_address` delegates to Mesa GL API dispatch. See [patch lines 520–524](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L520-L524).
- [IMPLEMENTED_IN_SOURCE] The frontend context selector currently requests `API_OPENGLES2` for ES and `API_OPENGL_CORE` for all desktop requests. See [patch lines 422–455](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L422-L455).
- [IMPLEMENTED_IN_SOURCE] OpenCE’s `ps4/CMakeLists.txt` includes `port/ps4_vk_wsi.cpp` and the matching frontend headers; the Mesa build script’s archive list includes `libps4gl.a`, `libzink.a`, RADV, ACO, NIR, Gallium, GL dispatch, and Mesa support archives. See [CMake lines 20–29](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/ps4/CMakeLists.txt#L20-L29) and [build-mesa.sh lines 40–50](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L40-L50).
- [IMPLEMENTED_IN_SOURCE] OpenCE documentation describes Zink on a Crema GNM RADV Mesa tree, the PS4 frontend, and a headless surface presented to VideoOut. Its documented application path is OpenGL ES, not Project Zomboid desktop compatibility GL. See [OpenCE BUILDING.md lines 174–184](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/docs/BUILDING.md#L174-L184).
- [UNKNOWN] OpenCE's public materials do not provide a target Vulkan feature/extension/limit/format dump or a Zink desktop compatibility-profile result for this PS4/model/firmware.
- [UNKNOWN] A successful OpenCE GLES application does not establish Zink OpenGL 4.3 compatibility, legacy GL entry-point behavior, PZ shader compilation, or PZ frame presentation.

## 3. Capability matrix

| Capability | Evidence | Status |
|---|---|---|
| OpenCE frontend source exists | PS4 frontend files are introduced by pinned patch | IMPLEMENTED_IN_SOURCE |
| RADV GNM source participates in expected Mesa tree | OpenCE build documentation calls for Crema's GNM Mesa; build script consumes that external tree | IMPLEMENTED_IN_SOURCE |
| OpenCE WSI path to VideoOut | Matching `port/ps4_vk_wsi.cpp` is compiled in the OpenCE app source list; docs describe WSI presentation | IMPLEMENTED_IN_SOURCE |
| Vulkan API version exposed by target | No target dump or immutable matching Mesa build | UNKNOWN |
| Instance/device creation and enabled extension list | Zink frontend initializes Mesa screen, but target reports are absent | UNKNOWN |
| Device core features / extension feature structs | No matching Mesa source pin and no target query | UNKNOWN |
| Descriptor, image, compute and vertex limits | No target query | UNKNOWN |
| Required Vulkan format properties for exact usage bits | No target query | UNKNOWN |
| Queue families, queue capability, command submission behavior | WSI/driver source exists but no matching source audit or target workload result | UNKNOWN |
| Memory heaps/types, allocation budget, external/direct-memory behavior | No target query for this build | UNKNOWN |
| Semaphores/fences/timeline behavior under Zink | Timeline semaphore is in the current Zink baseline; PS4 execution is not measured | UNKNOWN |
| Vulkan validation-layer availability | OpenCE Meson explicitly sets `-Dvulkan-layers=`; validation layer artifact/use is not established | NOT_IMPLEMENTED |
| RADV shader compiler selected/configured | Build options select AMD Vulkan driver and disable LLVM; static archive list includes ACO | IMPLEMENTED_IN_SOURCE |
| RADV compile/link result for Orbisboid | No complete Mesa build/link in this repository | NOT_IMPLEMENTED |
| Vulkan/Zink execution on this target for this stack | No Orbisboid target test | UNKNOWN |
| Zink compatibility GL 4.3 advertised on target | No PS4 capability report or actual GL context result | UNKNOWN |
| OpenCE stack syntax-only code tests | Existing Orbisboid adapter history reports syntax-only cross-target success | COMPILES_ONLY |
| OpenCE's own GLES workload | Public project documents a working PS4 app; not independently reproduced in this audit | UNKNOWN for this audit |

- [INFERRED] These labels separate code existence from compile, link, execution, and workload proof. No Vulkan capability is marked VERIFIED_ON_PS4.

## 4. Compatibility-profile patch verdict

- [IMPLEMENTED_IN_SOURCE] The OpenCE PS4 frontend maps every non-ES request to `API_OPENGL_CORE`; Orbisboid's patch changes only that field to `API_OPENGL_COMPAT`.
- [INFERRED] The local patch is necessary if Mesa's state tracker must receive a compatibility-profile request for PZ legacy calls.
- [UNKNOWN] It is not sufficient evidence that the selected Zink revision creates compatibility contexts, preserves all required legacy operations, or exposes them in GL dispatch.
- [UNKNOWN] It is also unknown whether the Mesa base has Zink compatibility-profile support configured/compiled, and whether the compatibility attribute structure is interpreted as expected on the selected revision.
- **Classification: necessary but insufficient.** Patch application itself remains unverified because the Mesa base is not pinned.

PZ evidence is in [PZ_OPENGL_MESA_ZINK_FEASIBILITY.md](../../../docs/research/PZ_OPENGL_MESA_ZINK_FEASIBILITY.md): static JAR references include immediate-mode, matrix-stack, legacy vertex-array and attribute-stack APIs; media includes GLSL 430/SSBO. That is evidence of the game's renderer surface, not proof every item is reached before its menu.

## 8. Mesa source recovery and deliberate replacement pin (2026-12-14)

### Historical provenance result

- [IMPLEMENTED_IN_SOURCE] The selected OpenCE revision remains `dcf1b836085829999a004afef86bb3c45d361642`. Its [`scripts/build-mesa.sh`](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh) uses `$HOME/ssbu-build/src/mesa`, clones that local tree and checks out the mutable name `origin/ps4` before `git am` of OpenCE's patch bundle.
- [UNKNOWN] The remote URL and object ID behind that local `origin/ps4` were not recorded in the OpenCE checkout, its script history, or the publicly inspectable source metadata. The current SSBU build script's separately pinned Mesa SHA is not evidence of the `origin/ps4` object consumed by OpenCE. The historical Mesa commit is **not recovered**.
- [IMPLEMENTED_IN_SOURCE] The public Crema snapshot at commit `475b8d5bd3498dbd5cfefe8175f98d017a017739`, [`patches/BASE.txt`](https://github.com/iHaiDeeZ/Crema/blob/475b8d5bd3498dbd5cfefe8175f98d017a017739/patches/BASE.txt), identifies its Mesa input as “DolphinPS4 Mesa 26.0.8” with `mesa-ps4.patch` and `mesa-ps4-aligned-vertex-fetch.patch`. This gives an attributable replacement lineage, but does not prove it equals OpenCE's lost historical branch tip.

### Selected immutable candidate and patch check

- [IMPLEMENTED_IN_SOURCE] The candidate Mesa upstream is `https://gitlab.freedesktop.org/mesa/mesa.git`, tag `mesa-26.0.8`, peeled commit `60e95b787857afbc9a00b693b91c0d9c8923a430` (tag object `f32a91e2ae2d2d9018f0177dbf8782e8369d0363`). The official Mesa release notes publish the source archive SHA-256 `caf1c0061a68e88dfa74967a7e780c0e85d65b6c4e334cd69095a5dc54ad78bc`, matching the archive used for this check. [Mesa tag/commit evidence](https://chromium.googlesource.com/chromiumos/third_party/mesa/%2B/refs/tags/upstream/mesa-26.0.8), [official release checksum](https://docs.mesa3d.org/relnotes/26.0.8.html).
- [IMPLEMENTED_IN_SOURCE] In an isolated temporary source tree, both Crema patches from the pinned Crema commit applied in listed order; its `port/mesa/ac_ps4_drm.c` overlay was included; all four commits in OpenCE `patches/mesa-opence.patch` applied with the OpenCE-prescribed `git am --keep-cr`; then `graphics/orbis-zink/mesa-patches/0001-request-compatibility-profile.patch` passed `git apply --check`. The OpenCE patch bundle SHA-256 is `eee1620eb04e6aa675861f5515cc7816c5b85a11b016bbd267a1b5fc51d09e56`; Crema patch hashes and overlay hash are recorded in [the source lock](../opence-source-lock.json).
- [INFERRED] This is a reasonable new base because the Crema revision contemporaneous with the OpenCE project names Mesa 26.0.8 and carries the PS4 GNM integration OpenCE describes. It is an explicit replacement lineage, not a reconstruction of the original `origin/ps4` checkout.
- [NOT_IMPLEMENTED] No configure, compile, link, or runtime test was run. Patch applicability is not a build result.

### Compatibility-profile status against the selected source

- [IMPLEMENTED_IN_SOURCE] OpenCE's patch adds `src/gallium/frontends/ps4/ps4_gl.c::ps4gl_create_context`; at the pinned patch's context-creation code it assigns `API_OPENGL_CORE` for desktop requests. The Orbisboid patch changes that single selector to `API_OPENGL_COMPAT`, and its hunk applies to the complete candidate stack.
- [IMPLEMENTED_IN_SOURCE] In the temporary candidate source tree, Mesa 26.0.8 includes compatibility-profile branches in `src/mesa/state_tracker/st_context.c:140` and `st_extensions.c:1353`; `src/gallium/drivers/zink/zink_screen.c:968` sets `glsl_feature_level_compatibility` alongside the 460 feature level. `src/gallium/drivers/zink/VP_ZINK_requirements.json:811-829` includes cumulative `VP_ZINK_gl43_baseline` requirements, and `src/gallium/drivers/zink/check_requirements/zink_check_requirements.cpp` checks Vulkan Profiles support. These are source observations, not results from a PS4 build.
- [INFERRED] These source paths make the one-line profile request a plausible frontend selection for Mesa's compatibility state tracker. They do not prove the PS4 Zink/RADV build will instantiate a 4.3 compatibility context, expose every legacy dispatch function used by PZ, or execute PZ GLSL 4.30/SSBO workloads.
- **Classification: necessary for the current OpenCE frontend's desktop compatibility request; source-applicable, but not sufficient to establish GL compatibility or runtime capability.** The Mesa release notes likewise say the GL version depends on the driver and compatibility contexts may report lower versions.

### Updated source-lock decision and residual build questions

- **Decision: NEW IMMUTABLE BASE SELECTED.** The historical Mesa source remains unknown; candidate source inputs are now immutable and their patch stack was checked. See [opence-source-lock.json](../opence-source-lock.json).
- [UNKNOWN] The OpenCE build instructions name LLVM/Clang 22 tools, while `scripts/build-mesa.sh` rewrites a linker path to `/usr/bin/ld.lld-21`. The corresponding Mesa cross-file, sysroot, tool versions, and resolution of that mismatch still need to be pinned before a reproducible hosted build.
- [UNKNOWN] The selected tree's `zink_check_requirements` checks Vulkan Profiles; the OpenCE Mesa script currently passes `-Dtools=`. Whether the checker is built and runnable in the PS4/OpenCE integration must be resolved in build planning. It is not itself evidence of Zink's GL string/profile.
- [UNKNOWN] PS4 Vulkan API/features/extensions/limits/formats, memory budget, WSI operation, Zink GL version/profile, legacy-call coverage, and actual PZ shader behavior remain unverified on hardware.
- [INFERRED] The next task is a hosted, pinned Mesa/OpenCE build with captured source/toolchain provenance, followed by a target-side Vulkan capability report and Zink context/version report. Do not begin LWJGL integration until those reports establish the required capability.

## 5. Smallest useful target capability test

- [IMPLEMENTED_IN_SOURCE] The public OpenCE patch exposes a Vulkan proc-address provider boundary and `ps4gl_initialize`; the current adapter calls the matching provider in `src/orbis_zink_opence_wsi.cpp`.
- [UNKNOWN] No existing OpenCE utility was found in the inspected build path that emits the full Vulkan feature, extension, limit, format, memory, queue, and Zink GL report needed here. OpenCE's normal package log is not documented as containing that full report.
- [INFERRED] A target-side program must execute because Vulkan capabilities are those reported by the PS4's exact RADV build and cannot be established from Linux-host Vulkan tools.
- [INFERRED] The minimal scope is a target-native capability-report mode linked to exactly one pinned OpenCE Mesa/RADV/Zink + WSI tree. It should resolve Vulkan entry points through the OpenCE provider; enumerate instance/device extensions, physical-device features (including relevant pNext feature structs), properties/limits, queues, memory heaps/types, and queried format properties/usage; then initialize Zink and record GL version/profile/GLSL/extensions and `zink_check_requirements` equivalent output.
- [INFERRED] Prefer embedding this report mode in the existing OpenCE host application for the first build if its app lifecycle can enter a pre-render report path; otherwise a small separate native ELF is necessary. A new PKG is only needed if there is no safe way to run that ELF under an existing package. No package has been created or approved in this phase.
- [NOT_IMPLEMENTED] The probe, report, package, and device execution do not exist yet.

### Report fields

At minimum record: device name/vendor/device ID, API and driver versions, queue families, device-local and host-visible memory heaps/types, all Vulkan core feature bits used by the exact checker, all device extensions, extension feature structs, Zink descriptor/compute/image limits, exact format feature flags for each required format, and WSI surface/swapchain details. Then record Zink's GL/GLSL strings, profile mask, extensions and checker verdict.

The format probe must call the appropriate Vulkan format-properties query for the exact image/buffer usage features listed by the selected source's checker; a format appearing in the supported-format list alone is not enough.

## 6. Hosted build reproducibility plan

### Inputs and commands established by OpenCE

- [IMPLEMENTED_IN_SOURCE] OpenCE documentation says WSL/Ubuntu, OpenCE/SSBU build tree, `clang-22`, `ld.lld-22`, and `llvm-ar-22`; its documented sequence is seed tree, clone OpenCE, build Mesa, then build OpenCE. See [BUILDING.md lines 178–185](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/docs/BUILDING.md#L178-L185).
- [IMPLEMENTED_IN_SOURCE] The pinned `build-mesa.sh` uses Meson/Mako from the Crema venv and `glslangValidator`; it configures static AMD Vulkan driver, Gallium Zink, desktop GL and GLES2, disables LLVM/AMD LLVM, enables PS4 GL and shader cache, disables several optional components and currently sets `-Dtools=`. See [lines 14–38](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L14-L38).
- [IMPLEMENTED_IN_SOURCE] It builds a selected archive closure including PS4 frontend, Zink, Gallium, Mesa/GL dispatch, RADV, AMD common, ACO, addrlib, Vulkan runtime/util, SPIR-V, NIR and support archives; the OpenCE host CMake links that closure with the matching WSI.
- [IMPLEMENTED_IN_SOURCE] There is a toolchain detail to reconcile: OpenCE documentation lists LLVM 22 tools for the guest; Mesa's script rewrites the linker path in the Crema cross-file to `/usr/bin/ld.lld-21`. The exact compiler, sysroot, cross-file, and versions used by the historical tree are not locked.
- [IMPLEMENTED_IN_SOURCE] Project `toolchain.lock.json` pins OpenOrbis v0.5.4. [UNKNOWN] The locally named SDK directory was not a Git checkout and exposes no compiler under its `bin/linux`; the current research session did not validate its installed provenance or a compatible OpenCE Mesa sysroot.

### Proposed CI stages

1. [NOT_IMPLEMENTED] Linux/Ubuntu hosted runner provisions exact OpenOrbis, libc++/header sysroot, LLVM/Clang, Meson/Ninja/Python/Mako, glslang and other host tools as pinned inputs.
2. [NOT_IMPLEMENTED] Fetch exact OpenCE commit and Mesa repository/object. Fail immediately if Mesa URL/SHA is missing; do not checkout a branch name.
3. [NOT_IMPLEMENTED] Apply upstream OpenCE patch series using its `git am` order; apply compatibility patch separately; save `git diff`, tree IDs and patch hashes as provenance.
4. [NOT_IMPLEMENTED] Configure with the OpenCE Meson flags and archive closure; explicitly decide whether to enable `tools=zink` so the checker is built. Since current script sets `-Dtools=`, checker availability must be independently resolved.
5. [NOT_IMPLEMENTED] Build static Mesa stack and OpenCE host with one consistent cross-file/sysroot/linker configuration; retain configure logs, build logs, archive hashes, ELF imports, package manifest and build provenance.
6. [NOT_IMPLEMENTED] Run the target-side Vulkan/Zink capability report on the PS4. A hosted compile/link result is not the device gate.

### Resource planning

- [UNKNOWN] OpenCE's pinned build docs/scripts do not specify peak RAM, disk, duration, or artifact sizes.
- [INFERRED] (planning estimate, not measurement) Budget at least 16 GiB RAM and 60 GiB free disk for a hosted full Mesa/RADV cross-build, based on the scale of comparable PS4 Mesa build trees. Measure actual CI peak usage before deciding runner class.
- [INFERRED] The current standard GitHub-hosted runner may be too constrained for a reliable first full build; use a disposable hosted VM with documented RAM/disk if the normal runner fails resource checks. Do not build Mesa on the Core 2 Duo laptop.
- [NOT_IMPLEMENTED] No CI workflow was created or executed.

## 7. Exact next gate and decision

**Decision: CONDITIONAL PASS.**

- [IMPLEMENTED_IN_SOURCE] OpenCE supplies a coherent Mesa/Zink/PS4 frontend + paired VideoOut WSI architecture and a source build path.
- [UNKNOWN] The exact Mesa base is not pinned, so the build is not yet reproducible.
- [UNKNOWN] No evidence establishes the target RADV feature/extension/limit/format set or Zink's compatibility GL 4.3 result.
- [NOT_IMPLEMENTED] The Orbisboid adapter is not linked to the full stack; no PS4 GL context or PZ workload has been tested.

**Exact next task:** recover the original Mesa checkout's remote URL and immutable `origin/ps4` commit from the source build tree/provenance. If unavailable, deliberately select a new immutable Mesa base and verify both OpenCE patch application and compatibility overlay against it, recording the deviation. Only then proceed to a hosted full-stack build and target capability report. Do not start LWJGL integration before that report passes.

## 8. Hosted-build preparation update — 2026-12-14

**Evidence labels:** `VERIFIED_ON_PS4`, `IMPLEMENTED_IN_SOURCE`, `COMPILES_ONLY`, `INFERRED`, `UNKNOWN`, `NOT_IMPLEMENTED`. No new item in this section is `VERIFIED_ON_PS4` or `COMPILES_ONLY`; no build was run for this update.

### 8.1 Mesa/DolphinPS4/Crema lineage

- [IMPLEMENTED_IN_SOURCE] The pinned OpenCE-PS4 `scripts/build-mesa.sh` starts from `$HOME/ssbu-build/src/mesa`, checks out mutable `origin/ps4`, tags it `opence-base`, applies `patches/mesa-opence.patch`, and later writes a refreshed patch bundle into the OpenCE checkout. It does not capture the Mesa remote URL or commit. See [the pinned script](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L8-L24) and its build/patch export at [lines 25–end](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L25-L70).
- [IMPLEMENTED_IN_SOURCE] The pinned Crema `patches/BASE.txt` says its Mesa basis is “DolphinPS4 Mesa 26.0.8” plus two named patches. It contains no DolphinPS4 commit ID, Mesa Git object, remote URL, or source archive checksum: [BASE.txt at Crema commit `475b8d5`](https://github.com/iHaiDeeZ/Crema/blob/475b8d5bd3498dbd5cfefe8175f98d017a017739/patches/BASE.txt).
- [IMPLEMENTED_IN_SOURCE] DolphinPS4's [build instructions](https://github.com/iHaiDeeZ/DolphinPS4/blob/a88bb252c492a69dfc1a6cbed3b4adf18213de38/BUILDING.md) and [build-mesa.sh at commit `859554a27ce30e3c81deb0ff3adaa55bb12f858a`](https://github.com/iHaiDeeZ/DolphinPS4/blob/859554a27ce30e3c81deb0ff3adaa55bb12f858a/scripts/build-mesa.sh) identify Mesa 26.0.8, but do not pin the upstream Mesa commit/archive hash. The current official Mesa tag resolves to commit `60e95b787857afbc9a00b693b91c0d9c8923a430` (“VERSION: bump for 26.0.8”), parent `62f238ed6c862e7867051c07a393d200a6b66f6c`; the release archive SHA-256 is `caf1c0061a68e88dfa74967a7e780c0e85d65b6c4e334cd69095a5dc54ad78bc`. These identify the public 26.0.8 release, not the undocumented DolphinPS4 checkout tree.
- [IMPLEMENTED_IN_SOURCE] The immutable object evidence also shows downstream files are not identical: Crema's pinned tree records Git blobs `43912a10e439836401806b526d5ec7961d240af8` (`mesa-ps4.patch`), `3993c0bed85109e71de3f47905ad1496dd5cca08` (aligned vertex patch), and `234d846ea25990c9d7307f41c022b1cc32e3164e` (`ac_ps4_drm.c`). DolphinPS4 commit `859554a...` records blob `888487895341980d27314abf7cbbe403f3e587a3` for its `mesa-ps4.patch`, no file at the aligned-patch path, and blob `45ddeff2145eb7c443eaf4e82a7bc9dca5bdcf56` for its overlay. Thus the Crema recipe is not byte-identical to that inspected DolphinPS4 snapshot. This does not identify which older Mesa tree the Crema patches targeted.
- [IMPLEMENTED_IN_SOURCE] The `ac_ps4_drm.c` overlay is a complete replacement source file placed at `src/amd/common/ac_ps4_drm.c`; the Crema patch series also registers that source in `src/amd/common/meson.build` and changes RADV/Mesa internals. It is not an independently usable file without those source changes.
- [UNKNOWN] No immutable DolphinPS4 Mesa source commit/tree or byte-for-byte equivalence with the official Mesa archive can be established from the inspected public build recipe. No additional, unrecorded Mesa modifications can be ruled out.
- [IMPLEMENTED_IN_SOURCE] The selected official Mesa 26.0.8 archive remains the deliberate replacement base. The previously applied source sequence was already checked in a temporary tree: both Crema patches, four OpenCE mail commits (`git am --keep-cr`), and the Orbisboid compatibility patch applied. This is patch applicability only. The new workflow repeats those checks and writes its resulting synthetic Git tree/commit IDs to the artifact manifest.

### 8.2 LLVM split and linker use

- [IMPLEMENTED_IN_SOURCE] OpenCE's pinned `scripts/build-mesa.sh` uses a Crema cross file whose compiler/archive commands are `clang-21`, `clang++-21`, and `llvm-ar-21`; it rewrites the PacBrew linker path to `/usr/bin/ld.lld-21`. Its generated cross file and target flags set `x86_64-pc-freebsd12-elf`.
- [IMPLEMENTED_IN_SOURCE] The pinned OpenCE `scripts/build-opence.sh` separately passes `clang-22`, `ld.lld-22`, and `llvm-ar-22` to `configure.py` for the x32 guest because the repository's PGO profile was produced with LLVM 22. The host eboot CMake toolchain is the LLVM 21 path (`toolchain/ps4-love-modern.cmake` and `toolchain/env.sh`). These are separate compiler stages, not a single-toolchain conflict.
- [IMPLEMENTED_IN_SOURCE] The workflow pins official LLVM 21.1.6 and 22.1.8 Linux x64 binary assets by SHA-256. LLVM 21.1.6 is also used to build the separately pinned libc++/libc++abi source. OpenCE only states LLVM 22 major for the guest; choosing 22.1.8 is a new immutable input, not a historical exact-version claim.
- [UNKNOWN] The original `mesa-ps4-cross.ini` came from an external `cemups4-build` tree and was not checked into either project. The workflow reconstructs a cross file from the pinned Crema script's target/ABI flags and OpenCE's `port/mesa-overlay` include path. This generated file has not been accepted by Meson yet; the first hosted configure is the validation gate. No LLVM 21/22 linker mismatch is claimed solved until it passes.

### 8.3 OpenOrbis sysroot and staged dependencies

- [IMPLEMENTED_IN_SOURCE] `toolchain.lock.json` pins OpenOrbis v0.5.4 archive URL and SHA-256 `3c7cd5bb593ca74fa1c13fd59f3938dc0fc07985167f7275063019e63abe4526`. The local SDK's previously checked key files matched its lock. The archive layout is `OpenOrbis/PS4Toolchain`.
- [IMPLEMENTED_IN_SOURCE] The inspected SDK tree does not provide the `cmake/ps4.cmake` or `bin/clang`-style aliases assumed by the PacBrew/OpenCE CMake files, and does not include the final `PS4_SYSROOT/lib/libz.a`. The workflow stages PacBrew's `vars/ps4.cmake` from commit `16f27e38760ea21eaf1187d0edbf4342c4a44021` (hash-checked), symlinks LLVM 21 tools in the temporary SDK root, and maps `create-fself` to the archive's `bin/linux` tool. This affects only the hosted temporary extraction.
- [IMPLEMENTED_IN_SOURCE] OpenCE `toolchain/build-libcxx.sh` pins LLVM source 21.1.6 and applies its PS4/musl compatibility edits. The workflow downloads the exact source archive with SHA-256 `ae67086eb04bed7ca11ab880349b5f1ab6f50e1b88cda376eaf8a845b935762b`, extracts only the script's selected directories, then runs the source script with the verified source tree. `prepare-sysroot.sh` and `opence-overlay.sh` are also invoked in the ephemeral build root.
- [IMPLEMENTED_IN_SOURCE] OpenCE `ps4/CMakeLists.txt` links `${PS4_SYSROOT}/lib/libz.a`. The workflow builds zlib 1.3.1 from the exact Mesa wrap source checksum `9a93b2b7dfdac77ceba5a558a580e74667dd6fede4585b91eefb60f03b72df23` as a static PS4 library. It stages libdrm 2.4.123 headers only from the Mesa wrap hash `a2b98567a149a74b0f50e91e825f9c0315d86e7be9b74394dae8b298caadb79e` and supplies header-only `libdrm_amdgpu.pc` metadata. This matches Crema's no-Linux-DRM PS4 approach; the exact Meson result is still untested.
- [UNKNOWN] A Meson/CMake configure has not established that the reconstructed sysroot, compiler aliases, feature-test/link flags, and static libc++/zlib inputs satisfy every selected source requirement.

### 8.4 Build dependencies, configuration, and checker

- [IMPLEMENTED_IN_SOURCE] Mesa 26.0.8 requires Meson `>=1.4.0` (`meson.build:7`); the workflow locks Meson 1.6.1 plus hashed Mako 1.3.2, MarkupSafe 2.1.5, and PyYAML 6.0.2 wheels. The pinned Mesa `meson.build:676-700` locates a native `glslangValidator` and requires >=12.2 for the AMD Vulkan BVH path. The workflow obtains glslang-tools 15.1.0 from the signed, dated Ubuntu 24.04 package snapshot.
- [IMPLEMENTED_IN_SOURCE] The workflow uses the OpenCE Mesa option set: `default_library=static`, `vulkan-drivers=amd`, `gallium-drivers=zink`, `opengl=true`, `gles2=enabled`, `ps4-gl=true`, `llvm=disabled`, `amd-use-llvm=false`, shader cache enabled, and optional drivers/components disabled. It retains `tools=` exactly as the pinned OpenCE script does and asserts the important effective Meson values through `meson introspect --buildoptions`.
- [IMPLEMENTED_IN_SOURCE] The static archive set is parsed from `RADV_LIBS` and `GL_LIBS` in the pinned OpenCE `ps4/CMakeLists.txt`, then each output is required as a Meson target before Ninja builds it. This avoids the upstream script's “skip target if absent” behavior and makes missing link inputs fail closed.
- [IMPLEMENTED_IN_SOURCE] Mesa 26.0.8 creates `zink_check_requirements` only when `with_tools.contains('zink')` (`src/gallium/drivers/zink/meson.build:120` and `check_requirements/meson.build:30-38`). It generates its profile header from `VP_ZINK_requirements.json` and Vulkan-Profiles, then enumerates Vulkan physical devices in `zink_check_requirements.cpp`. The OpenCE build deliberately disables it with `-Dtools=`. A host run queries the host Vulkan implementation; this is not a PS4 capability result. The PS4 result still needs a pre-render reporting path using OpenCE's matching loader/WSI/RADV.
- [NOT_IMPLEMENTED] No checker is run by this workflow and no PS4 capability-reporting mode is added here.

### 8.5 Workflow and resource policy

- [IMPLEMENTED_IN_SOURCE] New manual-only workflow: `.github/workflows/orbisboid-opence-mesa.yml`; the pinned helper is `graphics/orbis-zink/ci/build-hosted.sh`. It uses `workflow_dispatch`, no release/push/PR trigger, minimal `contents: read`, immutable action SHAs, a concurrency lock that does not cancel active builds, and 7-day artifact retention. It does not make a PKG.
- [IMPLEMENTED_IN_SOURCE] The job uses the Ubuntu 24.04 OCI image by immutable digest and Ubuntu apt snapshot `20261214T000000Z`, pins direct package versions and pip wheel hashes, and captures the installed package/version list.
- [IMPLEMENTED_IN_SOURCE] It fails before source downloads unless the runner has at least 8 CPUs, 16 GiB available RAM, and 60 GiB free disk. These are minimum planning bounds, not measured exact requirements. Official GitHub standard public Ubuntu runners are 4 CPU/16 GB RAM/14 GB SSD; the standard label will fail the gate. The recommended 16-core larger runner is 64 GB RAM/600 GB SSD and is billed even on public repositories; GitHub also documents payment/spending prerequisites. See [standard runner specifications](https://docs.github.com/en/actions/reference/runners/github-hosted-runners#standard-github-hosted-runners-for-public-repositories), [larger runner sizes](https://docs.github.com/en/actions/reference/runners/larger-runners#machine-sizes-for-larger-runners), and [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions).
- [UNKNOWN] Peak RSS, run time, static-library artifact size, and final ELF size have not been measured. The first build's actual measurements and hashes will be retained. The 7-day artifact's fit within the account's remaining Actions storage is not established.

### 8.6 Pipeline stage status

| Stage | Prepared status | Evidence/limit |
|---|---|---|
| Source and tool pins | `IMPLEMENTED_IN_SOURCE` | Exact URLs/revisions/hashes in `opence-source-lock.json`; historical DolphinPS4 tree lineage remains unknown |
| Patch sequence | `IMPLEMENTED_IN_SOURCE` | Prior temporary source applicability check; CI repeats checks and records tree/commits |
| Toolchain staging | `IMPLEMENTED_IN_SOURCE` | Pinned SDK/LLVM/PacBrew CMake shim and OpenCE sysroot scripts; not configured on target yet |
| Meson configuration assertions | `NOT_IMPLEMENTED` until CI execution | Helper has options and fail-closed assertions; no Meson configure was run in this task |
| Mesa/RADV/Zink archives | `NOT_IMPLEMENTED` until CI execution | No full Mesa compilation performed |
| OpenCE host link/FSELF | `NOT_IMPLEMENTED` until CI execution | No CMake/Ninja host link performed |
| PS4 Vulkan/Zink report | `NOT_IMPLEMENTED` | Requires later target execution; compile is not runtime evidence |
| OpenGL 4.3 Compatibility | `UNKNOWN` | Not claimed by the profile-request patch or this pipeline |

**Next gate:** first publish/register this manual workflow on the default branch, then explicitly dispatch it only on a suitable, authorized runner. Review configure/build/link logs and artifact provenance. A successful CI run may advance only to `COMPILES_ONLY`; the next technical gate remains a PS4 Vulkan/Zink capability report. No LWJGL integration should begin until that report supports the required context/profile.

## 9. Hosted workflow preflight correction — 2026-12-14

### PacBrew CMake toolchain identity

- [VERIFIED] At PacBrew `ps4-openorbis` commit `16f27e38760ea21eaf1187d0edbf4342c4a44021`, `vars/ps4.cmake` is a real CMake toolchain file. Its source begins with `cmake_minimum_required(...)`, sets `CMAKE_SYSTEM_NAME Generic`, and declares compiler/linker paths below `${OPENORBIS}/bin`. The pinned source is [vars/ps4.cmake](https://github.com/PacBrew/ps4-openorbis/blob/16f27e38760ea21eaf1187d0edbf4342c4a44021/vars/ps4.cmake); SHA-256 `2b74e57e47fcb4aaead0006d0c1a91f1222002cd572b0e6b0e4ca6d9e0e86dc4`.
- [VERIFIED] The quoted shell wrapper is a different file, `vars/openorbis-cmake`, SHA-256 `0a32ce4e9a41e91df50e036f9f22b2aafac2778ae8286b8b7fc84fafb38aa38a`. It executes CMake and supplies `-DCMAKE_TOOLCHAIN_FILE=${OPENORBIS}/cmake/ps4.cmake`. It must not be installed as a `.cmake` file. The hosted helper invokes `cmake` directly, so it does not need or install the wrapper.
- [IMPLEMENTED_IN_SOURCE] The helper stages the actual `vars/ps4.cmake` at `${OPENORBIS}/cmake/ps4.cmake`, validates its CMake identity/system-name markers, and creates the tool names the toolchain requires. This modifies only its temporary hosted SDK extraction.
- [IMPLEMENTED_IN_SOURCE] The zlib configure no longer overrides the toolchain's `CMAKE_SYSTEM_NAME=Generic` with `FreeBSD`. It retains the compiler target `x86_64-pc-freebsd12-elf`; the Mesa Meson cross file independently declares its host machine as `freebsd`, as the pinned Crema recipe does.

### Sysroot and stage accounting

- [IMPLEMENTED_IN_SOURCE] The helper now checks the OpenOrbis linker script, C/POSIX headers, CRT objects, libc/import libraries, compiler builtins, unwind library, generated compiler aliases, and FSELF tool before proceeding. After OpenCE libc++ and overlay steps, it checks libc++/libc++abi headers and archives plus the overlay headers used by the toolchain. The resulting local archive contents are not evidence that these checks pass on the hosted extraction; CI must run them.
- [IMPLEMENTED_IN_SOURCE] Provenance now separates Mesa configuration from archive compilation, OpenCE guest configuration from compilation, and host CMake configuration from host linking/FSELF generation. A completed workflow is labeled `COMPILES_ONLY`; PS4 runtime remains `NOT_TESTED`, and OpenGL 4.3 Compatibility remains `UNKNOWN`.
- [IMPLEMENTED_IN_SOURCE] Static archive targets are derived from the pinned OpenCE `RADV_LIBS` and `GL_LIBS` definitions and checked against Meson's generated target list before Ninja runs. The final archive list is still subject to the first real Meson/CMake configuration and link.
- [UNKNOWN] No Meson/CMake configure, compilation, or ELF link has been run. Static inspection cannot validate the generated cross-file, target dependency graph, toolchain aliases, or OpenCE CMake integration. A successful static check of this correction is not a build result.

### Dispatch gate after correction

The shell/JSON/YAML and diff checks must pass before registration. The manual workflow is not safe to dispatch on the standard runner because the required resource preflight intentionally rejects it; dispatch only after a suitable runner is configured and billing is explicitly understood. Do not treat dispatch readiness as technical build validation.
