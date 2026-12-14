# Orbisboid

Orbisboid is an experimental effort to run Java applications natively on PlayStation 4 using an Orbis-compatible Java runtime. The long-term goal is to run Project Zomboid Build 42 on PS4. This is not a playable game port.

## Current status

- **Java runtime — `VERIFIED_ON_PS4`:** Java 25.0.4-internal starts through the native runner; `JNI_CreateJavaVM` returned success and the smoke class executed. The runtime reported `os.name=Orbis` and `os.arch=amd64`.
- **PZ class access — `VERIFIED_ON_PS4`:** the non-initializing class-load diagnostic loaded `zombie.gameStates.MainScreenState`, `zombie.network.GameServer`, and `org.lwjgl.Version`; reflection succeeded. The separate PSPZ00006 LWJGL version diagnostic passed and reported LWJGL `3.4.1-snapshot`.
- **Graphics — `SOURCE_ONLY` / `COMPILES_ONLY`:** Piglet/EGL/GLES2 and preliminary OpenCE Zink adapter sources exist. Mesa/RADV/Zink has not been configured, built, linked, or tested on PS4.
- **Project Zomboid — `NOT_TESTED`:** the full game has never launched on PS4. Linux native libraries cannot be loaded on Orbis as-is; GLFW, desktop OpenGL, game JNI dependencies, audio, video, physics, networking, Steam, and other native integrations remain unresolved.

See [the project handoff](docs/PROJECT_STATUS_AND_HANDOFF.md) for the evidence, source pins, branch inventory, exact stop point, and continuation plan. The dedicated [PZ graphics feasibility report](docs/research/PZ_OPENGL_MESA_ZINK_FEASIBILITY.md), [OpenCE capability gate](docs/research/OPEN_CE_RADV_CAPABILITY_GATE.md), [Zink requirements](graphics/orbis-zink/research/ZINK_VULKAN_REQUIREMENTS.md), and [hosted build guide](graphics/orbis-zink/HOSTED_BUILD.md) retain the deeper research.

## Architecture at a glance

1. OpenJDK 25 Orbis sources and export tools build the PS4 runtime. Ordinary native-runner builds use the existing runtime and do not rebuild the JDK.
2. A native OpenOrbis ELF loads `libjvm.prx`, resolves the Orbis initialization/JNI exports, initializes HotSpot, and invokes Java code through JNI.
3. Project Zomboid’s Java classes sit above LWJGLx/GLFW and native JNI libraries. They are not yet connected to a working Orbis desktop graphics/window system.
4. The selected graphics research path is a coherent OpenCE PS4 frontend + matching Mesa/RADV/Zink/VideoOut stack. The compatibility-profile overlay only changes a context request; it does not establish feature support.

## Repository map

- `runner/` — primary Java 25 native runner and smoke class.
- `diagnostics/` — PRX export, Java class-loading, and LWJGL-version diagnostics.
- `patches/`, `versions/`, `common/`, `build.py`, `tools/` — pinned OpenJDK port inputs and runtime build/export machinery.
- `graphics/orbis-egl/` — experimental Piglet EGL/GLES2 foundation.
- `graphics/orbis-zink/` — preliminary adapter, source lock, hosted build preparation, and graphics research.
- `.github/workflows/` — runtime and native runner workflows; the OpenCE Mesa workflow is manual and its registration PR must be checked before dispatch.
- `docs/` — status, build guidance, compatibility findings, and research.

## Build and test

See [docs/BUILD_GUIDE.md](docs/BUILD_GUIDE.md) for verified local runner and diagnostic commands. Building the native runner does not rebuild the JDK. Do not run the OpenJDK build merely to use the already available PS4 runtime. The OpenCE Mesa workflow is an expensive hosted build and has not yet run; use [HOSTED_BUILD.md](graphics/orbis-zink/HOSTED_BUILD.md) and review runner availability and cost before dispatch.

Local build success, package validation, source patch application, and hosted compilation are distinct evidence levels. None alone proves PS4 graphics capability or PZ compatibility. The project’s current documented state uses `VERIFIED_ON_PS4`, `COMPILES_ONLY`, `SOURCE_ONLY`, `CONFIGURED_NOT_BUILT`, `NOT_TESTED`, `UNKNOWN`, and `BLOCKED` precisely; see the handoff for definitions.

## Important limitations

- No full Project Zomboid startup or gameplay has been tested on PS4.
- The PZ installation inspected locally is Build 42-era/RC3 metadata; an exact numeric game build was not established.
- Piglet provides GLES2, not the desktop compatibility OpenGL used by PZ.
- The Mesa/Zink source stack and actual PS4 Vulkan capabilities remain unverified.
- No Linux `.so`, Windows `.dll`, or macOS `.dylib` from the game installation is an Orbis module.
- Keep the original game files and the working Java runtime separate; no project build step should overwrite either.

## Existing JDK build subsystem

This repository retains the pinned OpenJDK 17, 21, and 25 Orbis build/export pipeline described in `versions.lock.json`, `toolchain.lock.json`, and `build.py`. Its source preparation and full runtime build are separate from the graphics and application runner work. Refer to the lock files and `docs/BUILD_GUIDE.md` before resuming; don’t substitute source revisions or toolchains based on the version number alone.

## License

The repository is GPL-2.0. The OpenJDK JNI headers retain their upstream GPLv2 with Classpath Exception notices. Consult each third-party source and its license before redistributing derived binaries or source.
