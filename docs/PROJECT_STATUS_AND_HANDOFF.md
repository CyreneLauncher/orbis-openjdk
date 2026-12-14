# Orbisboid project status and handoff

**Audit snapshot:** 2026-12-14. This handoff supersedes earlier project-status wording where later confirmed results differ. It records evidence, not a claim that Project Zomboid is playable.

## 1. Project objective

Orbisboid aims to run Project Zomboid Build 42 directly on a PS4 by combining the existing Java 25 Orbis runtime with an Orbis-native window, graphics, input, and game-native compatibility layer. The long-term goal is a usable game launch. The current milestone is still establishing a reproducible PS4 graphics stack and then connecting it to the game’s actual LWJGL startup path.

## 2. Status vocabulary

- **VERIFIED_ON_PS4** — reported result from execution on the target console.
- **COMPILES_ONLY** — a native/source component compiled, without implying link or device execution.
- **SOURCE_ONLY** — implementation or research files exist; no relevant complete build is established.
- **CONFIGURED_NOT_BUILT** — configuration/build recipe exists but has not completed configuration or compilation.
- **NOT_TESTED** — no applicable test has run.
- **UNKNOWN** — the available evidence cannot answer the question.
- **BLOCKED** — a specific missing dependency or decision prevents the next stage.

These describe evidence levels. Source presence is not runtime support; package validation is not console compatibility; a hosted build is not a PS4 test.

## 3. Current architecture

### Java runtime and native invocation

**VERIFIED_ON_PS4:** OpenJDK 25.0.4-internal runs on PS4 firmware 9.00 with GoldHEN. The native Orbis application loads `libjvm.prx`, resolves the Orbis runtime exports and `JNI_CreateJavaVM`, initializes the VM successfully, and executes a Java smoke class. The smoke output reported `java.version=25.0.4-internal`, `os.name=Orbis`, and `os.arch=amd64`.

The runtime is separate from this ordinary application/graphics build. Do not rebuild or replace it during graphics work. Runtime sources are identified by `versions.lock.json`, `toolchain.lock.json`, `patches/25/0001-orbis-port.patch`, and `build.py`. The JDK 25 source base is `b33cb4d762011f1671fe2f07ec76515aa596fe65`; the Orbis patch SHA-256 is `2e2785e0417df4f91013a064e7d38fc703a7c2d0b58742898cc7e93a3e9bebfc`.

The main runner is under `runner/`, with its smoke Java source, native JNI entry point, Makefile, package recipe, and README. The known-good runner identity is PSPZ00004. Its source/build instructions are in [the build guide](BUILD_GUIDE.md). Local generated ELF/FSELF/PKG files are ignored; the workflow artifact and user-reported hardware result are separate evidence.

### Project Zomboid

The inspected local installation is `/media/adam/7FF8-53A9/projectzomboid/`. Its metadata identifies a Build 42-era RC3 installation; the exact numeric build was not established. The main class is `zombie.gameStates.MainScreenState`; LWJGL is 3.4.1.

**VERIFIED_ON_PS4 (user-reported):** a class-loading diagnostic loaded `zombie.gameStates.MainScreenState`, `zombie.network.GameServer`, and `org.lwjgl.Version` with initialization disabled; reflection succeeded for all three. A separate PSPZ00006 diagnostic initialized `org.lwjgl.Version`; `Version.getVersion()` returned `3.4.1-snapshot`, and the diagnostic reported `FINAL_STATUS=PASS`.

These tests do not initialize the game states, create a GLFW window, render, load game JNI libraries, or launch gameplay. The full game has **NOT_TESTED** on PS4. The installed Linux `.so` files are not Orbis PRX modules and must not be loaded as if they were.

### Graphics layers

| Layer | Location | Evidence/status | Boundary |
|---|---|---|---|
| Piglet/EGL/GLES2 | `graphics/orbis-egl/` | **COMPILES_ONLY** per prior local build record; not integrated or verified on PS4 | GLES2 surface/context foundation. Not desktop OpenGL and not sufficient evidence for PZ. |
| OpenCE PS4 frontend / WSI | External source pinned in lock | **SOURCE_ONLY** | The matching PS4 frontend/VideoOut path is part of the selected stack. No Orbisboid link or device test. |
| Mesa/RADV | External Mesa candidate plus Crema/OpenCE patches | **CONFIGURED_NOT_BUILT** as project recipe; actual Meson configuration has not run | Provides the Vulkan driver side needed by Zink, subject to target execution/capabilities. |
| Zink | Mesa component and preliminary Orbisboid adapter | **SOURCE_ONLY**; adapter syntax-only compilation was reported earlier | Translates desktop GL to Vulkan. No full archive/link or PS4 workload. |
| LWJGL/GLFW integration | Not implemented | **BLOCKED** on a verified desktop GL/context and Orbis window/event/proc-address path | Linux GLFW/native libraries cannot be selected by spoofing Linux platform identity. |

The compatibility overlay requests a compatibility profile from the OpenCE frontend. It does not implement compatibility functions and does not prove that Zink advertises OpenGL 4.3 Compatibility.

## 4. Verified milestones and evidence locations

| Milestone | Status | Evidence |
|---|---|---|
| JVM PRX load and four export lookups | **VERIFIED_ON_PS4** | User-reported PRX diagnostic output; source in `diagnostics/prx-export-check/`. V1 completed symbol checks then crashed on termination; V2 remained alive until manually closed. Neither invokes JNI. |
| Java 25 VM creation and smoke execution | **VERIFIED_ON_PS4** | User-reported PSPZ00004 runner result; runner source/package recipe in `runner/`. |
| PZ class lookup and safe reflection | **VERIFIED_ON_PS4** | User-reported PSPZ00005 result; Java test in `diagnostics/pz-class-load/`, runner in `diagnostics/pz-class-load-runner/`. The diagnostic uses non-initializing class lookup. |
| LWJGL version-class initialization | **VERIFIED_ON_PS4** | User-reported PSPZ00006 `FINAL_STATUS=PASS`; Java source in `diagnostics/pz-lwjgl-version/`, native runner/package recipe in `diagnostics/pz-lwjgl-version-runner/`. |
| Local diagnostic package validation | **NOT_TESTED** (on PS4) | OpenOrbis PkgTool validation passed on the host per the build guide/packaging record. This does not establish PS4 installation or execution. |
| PZ game startup/rendering | **NOT_TESTED** | No game execution or first-window result. |
| Mesa/RADV/Zink build and PS4 capabilities | **NOT_TESTED** | No hosted workflow run; no target Vulkan/Zink report. |

Hardware logs were retrieved by the user, but the logs themselves are not checked into this repository. Treat the console outcomes above as user-confirmed results; do not cite an absent committed log as independently reproducible evidence.

## 5. Repository structure and inventory

- `build.py`, `tools/`, `patches/`, `common/`, `versions/`, `versions.lock.json`, `toolchain.lock.json` — OpenJDK port preparation/build/export subsystem.
- `runner/` — primary Java 25 native runner, smoke class, and PSPZ00004 package recipe.
- `diagnostics/prx-export-check/` and `diagnostics/prx-export-check-v2/` — PRX load/export checks; V2 has a separate keepalive behavior and package identity.
- `diagnostics/pz-class-load/` and `diagnostics/pz-class-load-runner/` — Java test and independent PSPZ00005 runner.
- `diagnostics/pz-lwjgl-version/` and `diagnostics/pz-lwjgl-version-runner/` — Java test and independent PSPZ00006 runner.
- `graphics/orbis-egl/` — Piglet/EGL/GLES2 fallback foundation.
- `graphics/orbis-zink/` — preliminary Zink bridge, compatibility patch, source lock, CI helper, build guide, runner spec, and detailed research.
- `docs/` — status, build, compatibility, continuation, and research reports.
- `.github/workflows/` — JDK runtime/native runner workflows, PRX diagnostic workflow, and the manual OpenCE Mesa workflow.

Generated build trees, diagnostic JARs, ELF/FSELF/PKG outputs, package staging directories, temporary fetched source, and logs are local artifacts. They are not required for a clean source handoff and should not be added merely because they exist locally. The Orbisboid OpenJDK patch, lock files, source, package recipes, and license notices are source inputs and must remain.

## 6. Source pins and hosted build state

The selected OpenCE graphics stack and detailed provenance are in [`graphics/orbis-zink/opence-source-lock.json`](../graphics/orbis-zink/opence-source-lock.json):

- OpenCE PS4 integration: `dcf1b836085829999a004afef86bb3c45d361642`.
- Mesa candidate: official Mesa 26.0.8, commit `60e95b787857afbc9a00b693b91c0d9c8923a430`; source archive SHA-256 `caf1c0061a68e88dfa74967a7e780c0e85d65b6c4e334cd69095a5dc54ad78bc`.
- Crema PS4 integration: `475b8d5bd3498dbd5cfefe8175f98d017a017739`, two ordered patches and `ac_ps4_drm.c` overlay with hashes in the lock.
- Four OpenCE Mesa patch commits are pinned in order and applied with `git am --keep-cr`; the Orbisboid compatibility-profile overlay hash is also locked.
- OpenOrbis SDK: v0.5.4 archive SHA-256 `3c7cd5bb593ca74fa1c13fd59f3938dc0fc07985167f7275063019e63abe4526`.
- PacBrew CMake toolchain file: `PacBrew/ps4-openorbis` commit `16f27e38760ea21eaf1187d0edbf4342c4a44021`.
- LLVM/Clang: 21.1.6 for Mesa/PS4 host and libc++ toolchain; 22.1.8 for OpenCE’s x32 guest stage. These roles are from inspected build scripts and are pinned in the lock.
- libc++/libc++abi and zlib are staged/built by the hosted helper; exact inputs and caveats are in the lock and [hosted build guide](../graphics/orbis-zink/HOSTED_BUILD.md).

**UNKNOWN:** OpenCE’s historical mutable `origin/ps4` Mesa remote and immutable commit were not recovered. The Mesa 26.0.8 official tree is a deliberate replacement; equivalence to the downstream DolphinPS4 tree is not proven. The patch sequence was source-applied in a temporary tree, but no Mesa configure/build was run.

The workflow source exists on the published branches `orbis-opence-hosted` and `register-opence-mesa`. PR #2, [Register OpenCE Mesa manual workflow](https://github.com/aidam1980/orbisboid/pull/2), is open and contains only `.github/workflows/orbisboid-opence-mesa.yml`. Do not treat the workflow as available from the default branch until that PR is merged by its owner; do not merge it as part of this handoff. It is manual-only. Its standard runner intentionally fails resource preflight; a suitable authorized runner with at least 8 CPUs, 16 GiB available RAM, and 60 GiB free disk is required by the current gate. Those are planning thresholds, not measured peak minima. A larger hosted runner may incur charges; see `graphics/orbis-zink/SELF_HOSTED_RUNNER.md` for disposable runner risks and requirements.

## 7. Git and publication snapshot

At the start of this handoff:

- Active local branch: `orbis-lwjgl-backend`, HEAD `dfa8980e564c2d7e88e6b5f7a6b827e743c83129`.
- The current branch has substantial staged, unstaged, and untracked work. It is not clean and has no remote tracking branch named `orbis-lwjgl-backend`.
- `orbisboid-jdk25-ci` points to the same `dfa8980…` commit and tracks `origin/orbisboid-jdk25-ci`.
- `orbis-opence-hosted` is published at `3001c5cb3c9559322a172399768be6f72522516a`; its commit contains the four-file hosted-source preparation.
- `register-opence-mesa` is published at `28cebe225400d77a09b614a1bd73acbf42ad40c2`; it contains the workflow-registration change.
- `main` is at `318d32b228bc155c05f54ac1a172aa48f73d98cc` in the inspected snapshot.
- PR #1 (Java runner workflow) is merged. PR #2 (manual OpenCE workflow registration) is open and unmerged.

### Unpublished local work inventory

The original worktree contained these staged source/document groups and additional untracked work; the status is not permission to stage all of it:

- **Documentation:** `README.md`, `docs/BUILD_GUIDE.md`, `docs/NEXT_STEPS.md`, `docs/PROJECT_STATUS.md`, `docs/PROJECT_ZOMBOID_COMPATIBILITY.md`, `docs/research/OPEN_CE_RADV_CAPABILITY_GATE.md`, `docs/research/PZ_OPENGL_MESA_ZINK_FEASIBILITY.md`, `graphics/orbis-zink/HOSTED_BUILD.md`, `graphics/orbis-zink/SELF_HOSTED_RUNNER.md`.
- **Diagnostics:** source, Makefiles, READMEs, and exact JDK 25 Orbis JNI headers under `diagnostics/prx-export-check{,-v2}/`, `diagnostics/pz-class-load/`, `diagnostics/pz-class-load-runner/`, `diagnostics/pz-lwjgl-version/`, and `diagnostics/pz-lwjgl-version-runner/`.
- **Graphics implementation:** `graphics/orbis-egl/` source/build definition and `graphics/orbis-zink/` adapter source, headers, preliminary Makefile, and compatibility patch.
- **Research/build infrastructure:** `graphics/orbis-zink/opence-source-lock.json`, `graphics/orbis-zink/ci/build-hosted.sh`, `graphics/orbis-zink/research/OPEN_CE_RADV_CAPABILITY_AUDIT.md`, `graphics/orbis-zink/research/ZINK_VULKAN_REQUIREMENTS.md`, `.github/workflows/orbisboid-opence-mesa.yml`, and `.github/workflows/prx-export-check.yml`.
- **Preserved but not publication candidates without review:** untracked `docs/research/txt.txt` (purpose unclear), failed package metadata in `diagnostics/*/package/artifact-backups/`, generated package staging files and ignored build artifacts. These are not deleted by this handoff. Do not publish the failed metadata or opaque text file without establishing their purpose.
- **Local ignore rules:** `.gitignore` had staged rules for build outputs and logs plus a later unstaged `.aider*` rule. The latter is developer-local and is not part of the project publication candidate.

No cleanup, runtime modification, game-file modification, build, package generation, or PS4 operation is part of this handoff.

## 8. Reproduction notes

### Main Java 25 runner

The exact local command pattern is in `docs/BUILD_GUIDE.md`; it uses the installed OpenOrbis toolchain and the matching JDK 25 `jni.h`/Orbis `jni_md.h` paths. It builds the runner and its smoke JAR, not the JDK. The separate package recipe stages SDK sample modules and creates the PSPZ00004 package. Generated outputs are intentionally ignored. Do not run these commands as part of documentation validation.

### Diagnostics

`docs/BUILD_GUIDE.md` records commands for the class-loading diagnostic and the relevant headers/toolchain. The LWJGL version Java JAR uses `make -C diagnostics/pz-lwjgl-version all`; its separate native runner/package targets are in the sibling `*-runner` directory. PRX export diagnostics use their own Makefiles. These build commands do not deploy automatically. The diagnostics have distinct package IDs and logs; preserve them and do not overwrite PSPZ00004/00005/00006 artifacts.

### Graphics

`graphics/orbis-egl/README.md` documents its local archive build. `graphics/orbis-zink/README.md` documents that adapter’s external header interface; it has not been linked. The Mesa workflow/helper is a hosted build recipe, not a ready-to-run local Mesa command. Read `HOSTED_BUILD.md` and the source lock; do not build on the low-memory development laptop.

### OpenJDK runtime

The root OpenJDK `build.py prepare 25` prepares source/header inputs only. A full runtime build is a separate, high-resource task and is not needed for runner or graphics work. The exact runtime build inputs remain in `versions.lock.json` and `toolchain.lock.json`.

## 9. Known blockers, ordered by impact

1. **BLOCKED — Desktop GL context path:** no Orbis GLFW/window/event implementation is connected to LWJGL. Mesa/RADV/Zink must first build/link and report actual target capabilities.
2. **UNKNOWN — OpenGL level/profile:** no PS4 Vulkan capability report, Zink GL strings/profile, or workload result exists. OpenGL 4.3 Compatibility is unproven.
3. **NOT_TESTED — Earliest game initialization:** the class-load probes disable initialization; MainScreenState startup and native initializer sequence have not run.
4. **BLOCKED — Native dependencies:** Linux `.so` game libraries are not loadable Orbis modules. Assimp, Bullet, pathfinding, lighting, networking, FMOD, Bink, ImGui, PZ executable JNI, and Steam-related paths need individual port/replacement/bypass decisions.
5. **UNKNOWN — Audio/video/Steam/offline path:** the first playable screen may require early native initialization or configuration not yet established from actual startup execution.
6. **UNKNOWN — PS4 memory budget:** the Linux launcher config asks for multi-gigabyte heaps; available app memory and safe Java heap need target measurements.
7. **Infrastructure gate:** hosted Mesa workflow registration is awaiting PR #2; no appropriate paid larger runner or configured disposable self-hosted runner is confirmed.

See [the OpenCE capability gate](research/OPEN_CE_RADV_CAPABILITY_GATE.md) and [the PZ graphics report](research/PZ_OPENGL_MESA_ZINK_FEASIBILITY.md) for source-level evidence and requirement matrices.

## 10. Continuation plan

1. Preserve and publish the reviewed source/docs without generated artifacts; keep PR #2 open and do not dispatch the expensive build until registration and runner cost/security are explicitly resolved.
2. After the manual workflow is available and a suitable authorized disposable runner is ready, run the pinned Mesa/OpenCE hosted build once. Capture stage logs/provenance and stop on the earliest failure.
3. If the stack compiles and links, obtain the actual PS4 Vulkan/Zink capability report: Vulkan API/driver, extensions/features, queues, memory, required formats/usages, WSI, GL/GLSL versions/profile/extensions, and the selected source’s requirement-check result.
4. Only if the report meets the needed desktop GL requirements, implement the smallest real Orbis window/context/proc/event integration at the exact LWJGL 3.4.1 boundary. A standalone graphics demo is not the PZ window milestone.
5. Resume PZ startup incrementally from the actual MainScreenState path, porting or replacing only native dependencies shown to block reaching and rendering the first menu frame. Keep original game files untouched.
6. Test the actual PZ startup on PS4 only after the required backend and native dependencies are available. A visible initial menu frame is the first-game-window success criterion; playable gameplay is a later milestone.

## 11. Do not repeat unnecessarily

- Do not repeat the successful Java 25 VM smoke, JNI export lookup, PZ non-initializing class loads/reflection, or LWJGL Version initialization unless a relevant source/runtime change invalidates them.
- Do not rebuild or replace the working JDK 25 runtime or `libjvm.prx` for graphics work.
- Do not rerun source patch applicability checks against the same locked inputs without a change or concrete failure.
- Do not treat `strings` output, successful PRX load, PkgTool validation, adapter syntax compilation, or a hosted compile as proof of exports, PS4 package acceptance, target graphics, or PZ compatibility.
- Do not mix OpenCE and ps4-kit Mesa/RADV/WSI internals, spoof Linux platform detection, or load game Linux `.so` files.
- Do not build Mesa on the Core 2 Duo/2 GiB laptop, start full game execution prematurely, or overwrite existing diagnostic package identities.
- Do not merge PR #2 or launch the hosted build without an explicit runner/cost decision.

## 12. Reference index

- [Build guide](BUILD_GUIDE.md)
- [Current project status](PROJECT_STATUS.md)
- [PZ dependency/compatibility inventory](PROJECT_ZOMBOID_COMPATIBILITY.md)
- [Next steps](NEXT_STEPS.md)
- [PZ OpenGL/Mesa-Zink feasibility](research/PZ_OPENGL_MESA_ZINK_FEASIBILITY.md)
- [OpenCE/RADV capability gate](research/OPEN_CE_RADV_CAPABILITY_GATE.md)
- [Detailed OpenCE/RADV source audit](../graphics/orbis-zink/research/OPEN_CE_RADV_CAPABILITY_AUDIT.md)
- [Zink Vulkan requirement matrix](../graphics/orbis-zink/research/ZINK_VULKAN_REQUIREMENTS.md)
- [Hosted build procedure](../graphics/orbis-zink/HOSTED_BUILD.md)
- [Self-hosted runner specification](../graphics/orbis-zink/SELF_HOSTED_RUNNER.md)
- [OpenJDK source pins](../versions.lock.json) and [toolchain pins](../toolchain.lock.json)
