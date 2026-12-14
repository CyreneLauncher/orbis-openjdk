# OpenCE RADV capability gate

## Executive decision

**CONDITIONAL PASS.** OpenCE remains the selected coherent path. Its historical Mesa `origin/ps4` commit was not recoverable; official Mesa 26.0.8 plus pinned Crema/OpenCE/Orbisboid patches is the deliberate replacement candidate. Source patches previously applied cleanly in an isolated tree. A pinned hosted workflow and staged toolchain recipe are prepared but have not run; configure, compilation, link, and target capabilities remain unverified. Do not begin LWJGL integration or claim OpenGL 4.3 Compatibility.

## Findings

- [IMPLEMENTED_IN_SOURCE] OpenCE commit: `dcf1b836085829999a004afef86bb3c45d361642`.
- [IMPLEMENTED_IN_SOURCE] Its `scripts/build-mesa.sh` checks out mutable `origin/ps4` from a local SSBU Mesa clone, then applies OpenCE's four-commit `mesa-opence.patch` series.
- [UNKNOWN] The historical Mesa remote URL and exact `origin/ps4` commit are not recoverable from the pinned OpenCE sources. The current SSBU script's separate base SHA is not demonstrably the same input and was not substituted.
- [IMPLEMENTED_IN_SOURCE] Replacement candidate: official Mesa tag `mesa-26.0.8`, commit `60e95b787857afbc9a00b693b91c0d9c8923a430`, plus Crema commit `475b8d5bd3498dbd5cfefe8175f98d017a017739`'s two PS4 patches and `ac_ps4_drm.c` overlay. This is not claimed to be the historical OpenCE base.
- [IMPLEMENTED_IN_SOURCE] The pinned Mesa archive checksum matches the official Mesa release note; both Crema patches, all four OpenCE patch commits, and the Orbisboid compatibility-profile patch were verified in sequence in a temporary source tree.
- [IMPLEMENTED_IN_SOURCE] OpenCE patch adds the PS4 frontend, Zink's application Vulkan entry point, headless Kopper surface and matching WSI/VideoOut route. Its frontend requests a core context for desktop GL.
- [INFERRED] Orbisboid's one-line compatibility-profile patch is necessary to request PZ's legacy GL API, but it is insufficient to prove Zink compatibility support or Vulkan capability.
- [UNKNOWN] The PS4's Vulkan features/extensions, descriptor and image limits, required format usages, memory, queues and synchronization remain unknown.
- [UNKNOWN] OpenGL 4.3 compatibility has not been linked, run or workload-tested on the target.
- [COMPILES_ONLY] The existing adapter has passed syntax-only cross-target compilation; this is not a full Mesa/RADV build.
- [VERIFIED_ON_PS4] Java 25 and the previously successful Java/LWJGL class tests are established project milestones, but they do not validate this graphics stack.

## Gate files

- [Source lock and unresolved pins](../../graphics/orbis-zink/opence-source-lock.json)
- [Zink Vulkan requirement matrix](../../graphics/orbis-zink/research/ZINK_VULKAN_REQUIREMENTS.md)
- [OpenCE RADV and device capability audit](../../graphics/orbis-zink/research/OPEN_CE_RADV_CAPABILITY_AUDIT.md)
- Prior PZ evidence: [PZ OpenGL/Mesa-Zink feasibility report](PZ_OPENGL_MESA_ZINK_FEASIBILITY.md)

## Next task

1. [IMPLEMENTED_IN_SOURCE] Hosted preparation is in [HOSTED_BUILD.md](../../graphics/orbis-zink/HOSTED_BUILD.md), [the manual workflow](../../.github/workflows/orbisboid-opence-mesa.yml), and [its helper](../../graphics/orbis-zink/ci/build-hosted.sh). This does not mean that the workflow has run.
2. [NOT_IMPLEMENTED] Register the manual workflow on the repository default branch, then dispatch it on a suitable authorized runner after reviewing larger-runner billing. Standard `ubuntu-24.04` intentionally fails the resource gate before source downloads.
3. [NOT_IMPLEMENTED] Inspect hosted Meson configuration, Mesa static build, and OpenCE ELF/FSELF link logs and outputs. Preserve the generated provenance. Do not build Mesa on the laptop.
4. [NOT_IMPLEMENTED] Obtain an actual PS4 Vulkan/Zink report through a pre-render mode in the matching OpenCE host path. A host `zink_check_requirements` run is not a PS4 result.
5. [NOT_IMPLEMENTED] Proceed to LWJGL only if the PS4 report supports the required GL level/profile and relevant features/formats.

## Scope and preservation

[IMPLEMENTED_IN_SOURCE] The initial gate preserved the working tree. This update adds only the hosted workflow/helper/build guide and updates the lock/audit/gate. Existing staged, unstaged and untracked work was preserved. No branch switch, Mesa configure/build, package, device operation, cleanup, or runtime/game modification occurred.

## Source recovery update (2026-12-14)

The historical Mesa SHA remains unknown, but the replacement source set is now pinned and the complete patch sequence is source-applicable. See [the detailed source recovery and patch validation](../../graphics/orbis-zink/research/OPEN_CE_RADV_CAPABILITY_AUDIT.md#8-mesa-source-recovery-and-deliberate-replacement-pin-2026-12-14) and [the machine-readable lock](../../graphics/orbis-zink/opence-source-lock.json). This does not establish a successful build or PS4 runtime capability.

The hosted cross-toolchain/sysroot pins and workflow are prepared, but remain unconfigured and unbuilt. The compatibility patch remains necessary for this frontend's desktop request, but source application does not prove that GL 4.3 Compatibility is available.

## Hosted pipeline preparation (2026-12-14)

The exact historical DolphinPS4 Mesa tree remains unrecoverable from the published recipes. The official 26.0.8 tag is now tied to immutable commit/archive pins; downstream tree equivalence is explicitly unknown. LLVM 21 is assigned to Mesa and the PS4 host; LLVM 22 is assigned to the OpenCE guest PGO build. The OpenOrbis archive is pinned, and the missing PacBrew CMake shim, libc++/libc++abi, and zlib are staged only in the ephemeral hosted environment.

The workflow is **prepared but unexecuted**. The runner default is the standard Ubuntu 24.04 hosted runner, which will fail resource preflight (4 CPUs, 14 GB SSD). A suitable larger x64 runner can be selected only through an explicit dispatch input and configured repository variable; larger runners are billed. See [hosted build guide](../../graphics/orbis-zink/HOSTED_BUILD.md) for the required specs, artifact contents, and command. The current verdict remains **CONDITIONAL PASS** until Meson config, Mesa archive compilation, and OpenCE ELF/FSELF linking complete. Even a successful build is only `COMPILES_ONLY`; PS4 runtime and GL 4.3 Compatibility remain unverified.

## Hosted workflow preflight correction (2026-12-14)

The pinned PacBrew source confirms that `vars/ps4.cmake` is the actual CMake toolchain file; the Bash wrapper is the separate `vars/openorbis-cmake` file. The helper stages the actual toolchain at `${OPENORBIS}/cmake/ps4.cmake` and does not install or execute the wrapper. The zlib CMake invocation was corrected to respect the toolchain's `CMAKE_SYSTEM_NAME=Generic` while retaining the FreeBSD target triple. The helper also checks the SDK CRT/import-library inputs and libc++/overlay outputs, and records configuration, compilation, and link stages separately.

These are source-level corrections only. Static syntax checks do not establish Meson/CMake configuration success. **Next task:** register the corrected manual workflow on the default branch, ensure the configured runner meets the resource threshold and billing is authorized, then dispatch once and inspect its configure/build/link outputs. Do not infer PS4 Vulkan or GL capability from CI completion.
