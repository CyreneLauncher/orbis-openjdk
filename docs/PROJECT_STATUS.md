# Project status

This concise status is maintained alongside the fuller [project handoff](PROJECT_STATUS_AND_HANDOFF.md). Use the handoff for provenance, build procedures, branch state, and continuation steps.

## Verified achievements

- **VERIFIED_ON_PS4:** Java 25.0.4-internal starts through the Orbisboid runner; `JNI_CreateJavaVM` returns success and the Java smoke program executes. It reports `os.name=Orbis` and `os.arch=amd64`.
- **VERIFIED_ON_PS4:** user-confirmed PZ classes `zombie.gameStates.MainScreenState`, `zombie.network.GameServer`, and `org.lwjgl.Version` load with initialization disabled; declared-method reflection succeeds.
- **VERIFIED_ON_PS4:** PSPZ00006 initializes `org.lwjgl.Version`; `Version.getVersion()` returns `3.4.1-snapshot`, and the diagnostic reports `FINAL_STATUS=PASS`.
- The PSPZ00005 diagnostic package passed local OpenOrbis PkgTool validation. This host-side package check does not establish PS4 installation or execution; the class load/reflection result above is separately user-confirmed on hardware.

## Implementation status

- **SOURCE_ONLY:** independent PRX, class-loading, and LWJGL-version diagnostic source and Makefiles are retained under `diagnostics/` with separate package identities.
- **COMPILES_ONLY:** the basic Piglet/EGL/GLES2 foundation and preliminary Zink adapter have prior local compilation evidence. Neither is integrated with PZ.
- **CONFIGURED_NOT_BUILT:** pinned OpenCE/Mesa/RADV/Zink hosted build pipeline. The workflow has not run; Mesa configuration, compile, static link, and FSELF generation are not established.
- **NOT_TESTED:** full Project Zomboid startup, GLFW/window creation, PZ rendering, and gameplay on PS4.

## Limitations and current gate

- PZ uses desktop OpenGL compatibility functionality and GLSL 3.30/4.30 according to inspected JAR/classes/resources. Piglet GLES2 is not a substitute.
- OpenGL 4.3 Compatibility, PS4 Vulkan capabilities, Zink profile/GLSL support, and the matching Mesa stack on hardware are **UNKNOWN**.
- Linux game `.so` libraries cannot be loaded as Orbis modules. Required native integrations for graphics, Assimp, physics, audio, video, networking, and Steam require ports, replacements, or proven bypasses.
- The class-loading test intentionally avoids initialization; it is not a game-startup test.

## Stop point and next milestone

The next gate is one pinned hosted Mesa/OpenCE build on an authorized runner with sufficient resources, followed—only if build/link succeeds—by an actual PS4 Vulkan/Zink capability report. Workflow registration is PR #2 and remains open; no Mesa build has been dispatched. See the [capability gate](research/OPEN_CE_RADV_CAPABILITY_GATE.md).
