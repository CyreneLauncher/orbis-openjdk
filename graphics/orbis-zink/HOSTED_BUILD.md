# Hosted OpenCE Mesa/RADV/Zink build

## Scope and status

This manual workflow prepares the pinned Mesa 26.0.8 + Crema PS4 + OpenCE stack, builds its Mesa static-library closure, and attempts to build OpenCE's PS4 guest and host ELF/FSELF. It does **not** build a PKG, modify the PS4 Java runtime, test the PS4, or establish desktop OpenGL 4.3 Compatibility.

The exact source and tool pins are in [`opence-source-lock.json`](opence-source-lock.json). The source lineage and toolchain caveats are recorded in [`OPEN_CE_RADV_CAPABILITY_AUDIT.md`](research/OPEN_CE_RADV_CAPABILITY_AUDIT.md).

## Required runner and cost gate

The job rejects a runner with fewer than 8 CPUs, less than 16 GiB available RAM, or less than 60 GiB free disk, before installing packages or downloading the build inputs. These are minimum planning gates, not measured peak requirements. Use an x64 Ubuntu 24.04 16-core runner (64 GiB RAM, 600 GB SSD) for the first full attempt.

The workflow defaults to standard `ubuntu-24.04`, which is free for a public repository but has 4 CPUs, 16 GB RAM and 14 GB SSD; it will stop at the resource gate. A configured larger runner is billed even for a public repository and GitHub documents payment/spending prerequisites. To use one:

1. Configure repository variable `ORBISBOID_MESA_RUNNER_LABEL` to the exact x64 Ubuntu 16-core runner label available to the account.
2. Confirm runner availability and billing with the repository owner.
3. Dispatch the workflow and explicitly enable `use_configured_larger_runner`.

No secret is required. Do not enable the larger-runner input unless the paid runner and its cost are understood. See [standard runner resources](https://docs.github.com/en/actions/reference/runners/github-hosted-runners), [larger runner sizes](https://docs.github.com/en/actions/reference/runners/larger-runners), and [Actions billing](https://docs.github.com/en/billing/concepts/product-billing/github-actions).

The job uses an immutable Ubuntu 24.04 OCI image digest and dated Ubuntu apt snapshot. Direct apt package versions and Python wheel hashes are pinned; the full installed package list is retained. This makes the inputs traceable and repeatable, but does not promise bit-for-bit output across toolchain/build nondeterminism.

## Run the workflow

The workflow is manual-only and has no push, pull-request, release, or schedule trigger. It must be registered on the repository's default branch before GitHub will list/dispatch it. After that registration has been handled by the repository owner, run:

```sh
gh workflow run orbisboid-opence-mesa.yml --ref orbis-lwjgl-backend \
  -f use_configured_larger_runner=false
```

The default value uses standard GitHub-hosted Ubuntu and should stop before downloads because its disk/CPU resources are below the gate. For a configured paid runner, set the repository variable above and explicitly pass `-f use_configured_larger_runner=true`.

The workflow has a six-hour limit, one concurrency group per ref, minimal `contents: read` permissions, SHA-pinned actions, and seven-day artifact retention. It does not publish a release or create a PKG.

## Hosted build stages

1. **Resource preflight:** verifies CPU, available memory and free disk before source or tool downloads.
2. **Host dependencies:** installs version-pinned packages from the signed Ubuntu Noble snapshot dated `20261214T000000Z`. Meson, Mako, MarkupSafe and PyYAML are installed from hash-pinned wheels.
3. **Source acquisition:** verifies SHA-256 for the official Mesa archive, OpenOrbis SDK archive, LLVM 21/22 release archives, Crema patches and overlay, OpenCE patch bundles, and PacBrew CMake shim. Git checkouts use immutable commits; OpenCE submodule gitlinks are recorded.
4. **Source assembly:** creates a synthetic Git baseline for the official Mesa archive, then applies Crema patch 1, Crema patch 2, the `ac_ps4_drm.c` overlay, all four OpenCE patches with `git am --keep-cr`, and the Orbisboid profile patch. The OpenCE application uses its pinned base commit and pinned PS4 patch. Every application is checked and the final commit/tree, applied commits, and diff are retained.
5. **Sysroot:** stages PacBrew's pinned `vars/ps4.cmake` CMake toolchain source as `${OPENORBIS}/cmake/ps4.cmake`, the path included by OpenCE's pinned `ps4-love-modern.cmake`. This is CMake code (`CMAKE_SYSTEM_NAME Generic`), not the shell wrapper. The distinct `vars/openorbis-cmake` file is a Bash command wrapper and is neither installed there nor needed because the helper invokes `cmake` directly. The stage maps LLVM 21 tools to the names the toolchain expects, builds pinned libc++/libc++abi 21.1.6 with OpenCE's scripts, verifies the libc overlay outputs, and cross-builds pinned zlib 1.3.1 as the required `libz.a`.
6. **Mesa configuration and build:** configures the exact OpenCE option set: static AMD RADV; Gallium Zink; desktop GL and GLES2; PS4 frontend; LLVM disabled for Mesa; shader cache enabled; optional drivers/features disabled as in the pinned script. It asserts selected effective Meson options, parses `RADV_LIBS` and `GL_LIBS` from the pinned OpenCE CMake source, fails if any target is missing, and builds only that closure.
7. **OpenCE guest and host ELF:** separately records guest configuration, guest compilation, host CMake configuration, and host link/FSELF stages. LLVM 22 is used for the x32 guest; LLVM 21 is used for the host toolchain and link. No package target is invoked.
8. **Evidence:** retains Meson summary/log/options, cross-file, source diffs and commit list, sysroot/toolchain report, host package list, full build logs, static archives, ELF/FSELF, `SHA256SUMS`, and `build-provenance.json`.

The exact command implementation is [`ci/build-hosted.sh`](ci/build-hosted.sh). It does not invoke OpenCE's packaging script, which also stages content and generates a PKG.

## Tools and inputs

| Role | Pin | Evidence |
|---|---|---|
| Mesa | 26.0.8, commit `60e95b787857afbc9a00b693b91c0d9c8923a430`, official archive SHA-256 in source lock | Official tag/source archive |
| OpenCE Mesa frontend/WSI | `dcf1b836085829999a004afef86bb3c45d361642` | OpenCE-PS4 |
| Crema GNM integration | `475b8d5bd3498dbd5cfefe8175f98d017a017739` | Two patches and source overlay are hash-checked |
| Orbis SDK | OpenOrbis v0.5.4, archive SHA-256 in source lock | SDK distribution includes target headers/libraries; workflow stages missing build aliases/shim separately |
| Mesa/PS4 host compiler | LLVM 21.1.6 | Mesa cross-file and libc++ recipe use LLVM 21 |
| OpenCE guest compiler | LLVM 22.1.8 | OpenCE `build-opence.sh` requests clang/lld/ar 22 for its LLVM 22 PGO profile; exact point release is now pinned |
| Host shader tool | Ubuntu Noble `glslang-tools` 15.1.0 package from dated signed snapshot | Mesa requires glslang >=12.2 when building AMD Vulkan BVH shaders |
| Target zlib | zlib 1.3.1 | Required by OpenCE host link as `PS4_SYSROOT/lib/libz.a` |
| libdrm headers | libdrm 2.4.123 | Header/pkg-config input only; PS4 submission uses GNM rather than Linux DRM |

The historical Mesa `origin/ps4` used by OpenCE was not recovered. DolphinPS4/Crema documentation names Mesa 26.0.8 but does not identify its exact Mesa Git commit/tree. The selected official archive is therefore a deliberate, verifiable replacement candidate, not a claim of downstream tree equivalence.

The PacBrew filenames are easy to confuse: at the pinned PacBrew commit, `vars/ps4.cmake` is the actual CMake toolchain file; `vars/openorbis-cmake` is the shell wrapper that invokes CMake with that toolchain. The helper pins and installs only the former at `OPENORBIS/cmake/ps4.cmake`, and invokes CMake directly. The CMake toolchain declares `CMAKE_SYSTEM_NAME Generic` and targets `x86_64-pc-freebsd12-elf`; the zlib configure does not override the system name with `FreeBSD`.

## Zink requirement checker

The pinned OpenCE Mesa script uses `-Dtools=`. In Mesa 26.0.8, `zink_check_requirements` is gated by `with_tools.contains('zink')`, and its build generates a Vulkan Profiles header from `VP_ZINK_requirements.json`. A host execution checks the host Vulkan device; it cannot report PS4 capabilities. This pipeline records the checker as `NOT_IMPLEMENTED` for target capability reporting. A later PS4 report must run through the matching OpenCE/RADV path and include device features, limits, formats, WSI, and Zink GL strings/profile. A successful hosted compile is only `COMPILES_ONLY`.

## Expected artifacts and limits

GitHub Actions artifact `orbisboid-opence-mesa-<run-id>` is retained for 7 days and contains:

- compressed Mesa static archive closure;
- OpenCE host ELF, FSELF and guest ELF if linking succeeds;
- source lock, source diff, applied commit/tree list, and generated cross-file;
- toolchain/package manifests, Meson configuration, logs, hashes, and provenance.

No artifact size is known before the first hosted build. The LLVM archives are downloaded only into the ephemeral runner and are not uploaded. The final static archives/ELF may be large; verify remaining Actions artifact storage before dispatch. The workflow does not delete prior artifacts or caches.

## What this does not establish

- Mesa configuration/build success until a workflow run actually completes.
- Successful OpenCE ELF link until CI produces and verifies it.
- PS4 loading or execution of the Mesa/RADV/Zink stack.
- Any Vulkan device capabilities or a Zink OpenGL version/profile.
- OpenGL 4.3 Compatibility support or Project Zomboid rendering.
- LWJGL integration; that remains gated on a PS4 capability report.
