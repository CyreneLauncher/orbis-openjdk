# Project Zomboid OpenGL and Mesa/Zink Feasibility Audit

**Scope:** read-only source and artifact investigation, except for this report. No renderer, runtime, game files, or package was changed; no game was run.

**Repository state at inspection:** branch `orbis-lwjgl-backend`. The worktree already contained staged, unstaged, and untracked changes (including the `graphics/` tree and diagnostics). Those changes were preserved. This report is the only file created for this task.

## Executive verdict

**CONDITIONAL GO — Mesa/Zink is the strongest general-OpenGL route, but PS4 OpenGL 4.3 compatibility support is not yet demonstrated.**

This is not a conclusion that the current Orbis Zink adapter works. The native bridge is a preliminary static archive interface; the full Mesa/RADV stack has not been built and linked in this repository, and it has not been run on PS4. The key outstanding proof is whether one pinned PS4 RADV/Mesa build, paired with its own VideoOut WSI, exposes the complete Vulkan feature/limit/format set Zink requires for the game’s actual GL workload and creates a compatibility context that works with LWJGL dispatch.

The game is not a core-profile-only OpenGL client. Its Build 42 JAR contains direct references to compatibility calls including `glBegin`/`glEnd`, `glMatrixMode`, `glVertexPointer`, and `glPushAttrib`/`glPopAttrib`; its media shaders include GLSL 4.30 and shader-storage-buffer syntax. Thus GLES2/Piglet is not a renderer substitute. The compatibility-profile patch changes one context-selection field only; it does not establish feature coverage.

The most practical direction is to keep the OpenCE PS4 Zink frontend and its matching WSI as one candidate stack, pin its Mesa base, then prove its Vulkan capabilities and GL behavior. Do not combine OpenCE and ps4-kit Mesa/RADV archives in one executable. After that gate, the largest integration job is a native Orbis path for the exact LWJGL/GLFW build used by the game, including window/context creation, GL function lookup, event and controller handling, and context/thread rules. Java 25, JNI, game class loading, and `org.lwjgl.Version` are already verified and are not repeated here.

## Evidence and limits

The inspected game copy is `/media/adam/7FF8-53A9/projectzomboid/`. `ProjectZomboid64.json` identifies `zombie/gameStates/MainScreenState` and `projectzomboid.jar`; the JAR is 65,682,033 bytes and bundles LWJGL Java classes. It is an installed binary distribution, not game source. Findings below use its configuration, class-file constant pools/bytecode, and shipped shader files. Bytecode references prove that code paths exist, but do not by themselves prove every reference is executed during initial menu rendering.

The inspected Orbis graphics source revisions are OpenCE-PS4 `dcf1b836085829999a004afef86bb3c45d361642` and ps4-kit `9c4db0d987978a6f8220df19c1b2b7f4ca25ffb1`. OpenCE’s commit includes a PS4 Gallium frontend and Zink/WSI patches, but its Mesa build script checks out a local SSBU Mesa `origin/ps4` without recording that branch’s immutable commit. ps4-kit’s build script names Mesa 26.0.8 and carries its own PS4 patch series. These are distinct Mesa/RADV integrations.

The current Orbisboid Zink adapter has only passed syntax-only cross-target compilation per the existing project record. It has not been linked with Mesa/RADV, packaged, or tested on PS4. “Implemented in source” below refers only to source in the cited project; “verified” is reserved for actual evidence at the stated layer.

## Actual Project Zomboid OpenGL requirements

### Startup path

Static bytecode inspection establishes this sequence:

1. `zombie.gameStates.MainScreenState.main(String[])` calls `org.lwjglx.opengl.Display.init()` at bytecode offset 28.
2. `Display.init()` calls `LWJGLUtil.getPlatform()`, configures GLFW hints based on that desktop platform, calls `glfwInit()`, queries the primary monitor/video mode, and creates the display mode. Orbis is not a recognized desktop LWJGL platform; spoofing Linux would select Linux native binaries and is not a solution.
3. The main method calls `JAssImpImporter.Init()` at bytecode offset 319 and `Bullet.init()` at offset 550. These occur before the main state/render loop and before the normal menu is reached. Their Linux JNI libraries are therefore early startup blockers unless those functions are ported or safely deferred by a game-side adaptation.
4. `zombie.core.Core` bytecode contains calls to `Display.create(PixelFormat)` (observed at offsets 74 and 111 in the relevant methods). `Display.create()` sets GLFW framebuffer hints, creates and shows a GLFW window, makes its context current, calls `GL.createCapabilities()`, performs an initial GL clear, swaps buffers, and records window dimensions. This is the first game-owned native GL dispatch boundary.
5. The later menu/game rendering uses PZ’s Java OpenGL renderer and shipped shader assets. Static evidence establishes API requirements in the renderer, but not the exact set of shaders or GL calls reached before the first visible menu frame.

`Display.create()` sets the GLFW client API to desktop OpenGL, but the inspected method does not itself request a 4.3 version/profile through GLFW context-version hints. It queries GL capabilities after context creation. Its OpenGL 4.3 capability check gates a debug callback under the debug path; it does not prove that every normal startup requires GL 4.3 at context-creation time. However, the installed shaders include GLSL 4.30 programs, and the game uses features associated with that level. A GL 4.3-compatible implementation is therefore the target for meaningful renderer coverage; whether the *first menu frame* can use a smaller subset remains unverified.

### Requirements matrix

| Requirement | Evidence in PZ | Required at startup? | PS4 implementation status | Confidence | Notes |
|---|---|---:|---|---|---|
| Orbis platform selection | `MainScreenState.main` → `Display.init`; `LWJGLUtil.getPlatform()` is queried before GLFW initialization | Yes | NOT_IMPLEMENTED | High | Add an explicit Orbis platform path. Do not fake Linux OS detection or load Linux `.so` files. |
| GLFW initialization, monitor/video mode, window | `org.lwjglx.opengl.Display.init()` calls `glfwInit`, primary monitor and video-mode queries; `Display.create()` calls window creation/show | Yes | NOT_IMPLEMENTED | High | No Orbis GLFW implementation is integrated. The PS4 fixed VideoOut screen can back a logical fullscreen window, but GLFW semantics and callbacks still need a native backend. |
| OpenGL context and function dispatch | `Display.create()` makes current and calls `GL.createCapabilities()`; GL calls are loaded through LWJGL native dispatch | Yes | COMPILES_ONLY | High | The Orbis Zink bridge requests a Mesa context and has `orbis_zink_get_proc_address`; it is not linked or wired into LWJGL. Thread/context migration and complete proc lookup remain unverified. |
| Compatibility profile | PZ bytecode references `GL11.glBegin/glEnd` (`TextureCombiner`, `TileGeometry$Drawer`), `glMatrixMode` (`PZGLUtil`, `TileGeometry$Drawer`), `glVertexPointer` (`WorldMapVBOs`), `glPushAttrib/glPopAttrib` (`Core`, `RenderTarget`, others) | Needed by renderer paths; first menu use not proven | NOT_IMPLEMENTED | High | Core-only contexts cannot satisfy these calls. The local patch switches `API_OPENGL_CORE` to `API_OPENGL_COMPAT`; it only requests the profile. |
| GLSL 3.3 and vertex attributes | Many installed shaders declare `#version 330`; PZ Java references generic vertex attrib/VBO and texture APIs | Likely before or during menu rendering | UNKNOWN | High | Requires shader compile/runtime evidence and corresponding Vulkan support. |
| GLSL 4.30 / SSBO / instancing | `media/shaders/basicEffect_instanced.vert` and `.frag` begin `#version 430 core`; `media/shaders/util/instancing.glsl` uses `layout(std430) buffer`; `skinning.glsl` declares a shader-storage buffer | Not proven for first menu frame; required when these rendering paths execute | UNKNOWN | High | These files establish that GL 3.3 alone is insufficient for all shipped rendering paths. They do not prove the first menu compiles them. |
| Framebuffer objects and render targets | PZ bytecode references `GL30.glBindFramebuffer`, framebuffer status checks, viewport and texture operations in `RenderTarget`, `RenderTexture`, and texture classes | Likely during renderer initialization/use | UNKNOWN | High | Mesa/Zink generally implements these paths, but no PS4 workload has been run. Required format combinations are not fully inventoried. |
| Legacy immediate/client arrays | `glBegin/glEnd`, `glMatrixMode`, `glVertexPointer`, attribute/client-state stack calls appear in game-class bytecode | Not required for merely opening an OS window; some are used by PZ renderer helpers | UNKNOWN | High | These are direct binary references, not guesses from the LWJGL version. Their exact reachability before menu display is not established. |
| GL sync objects | No `glFenceSync`/`glClientWaitSync` references were found in the scanned PZ and ImGui classes | Unknown | UNKNOWN | Low | Absence in this scan is not proof that no runtime path or native code uses sync. Mesa’s own GPU fences are separately required for safe presentation. |
| Textures/formats/MSAA | `Display.create` forwards depth, stencil, sample and other pixel-format hints; PZ texture/FBO bytecode uploads and reads textures; game config and shader assets contain varied paths | Some texture use is early; exact initial format set unknown | UNKNOWN | Medium | Must capture actual GL format/extension use. A VideoOut swapchain format alone does not establish offscreen texture/render-target support. |
| GLFW input/events/controller | PZ uses GLFW through `Display`, input and callbacks; PS4 has controller APIs but no LWJGL GLFW Orbis backend here | Needed for interactive use; not for a static first frame | NOT_IMPLEMENTED | High | Use SDL/OpenOrbis or libScePad behind a GLFW Orbis implementation. A display-only context is not an interactive game milestone. |
| JAssImp / Bullet JNI | `MainScreenState.main` unconditionally calls `JAssImpImporter.Init()` then `Bullet.init()`; game has Linux `natives/libjassimp64.so` and `libPZBullet64.so` | Yes on current entry path | NOT_IMPLEMENTED | High | Linux x86-64 GNU libraries depend on glibc/libstdc++ and cannot be loaded as Orbis PRX. Need source ports/Orbis JNI replacements or a validated defer/disable path. |
| Audio / FMOD | Linux `libfmod*.so` and `libfmodintegration64.so` exist; sound initialization is not established as a prerequisite for the first GL window by this inspection | Probably deferrable for a silent window; gameplay audio later | UNKNOWN | Medium | Plan `-nosound` or a controlled audio-off path only after confirming startup semantics; later port FMOD integration or replace audio. |
| Java runtime/JNI | Java 25.0.4, JNI startup and class loading are already verified on actual PS4 | Yes | VERIFIED | High | This report does not repeat those tests. Existing JDK remains untouched. |

### Specific legacy API interpretation

The evidence is stronger than a generic claim that the game might use “old OpenGL.” The JAR has call references for immediate-mode `glBegin`/`glEnd`, matrix mode, vertex pointer arrays, and attribute stacks. For example, `TextureCombiner` bytecode calls `glBegin`, `glVertex2d`, and `glEnd`; `TileGeometry$Drawer` calls matrix mode, immediate-mode drawing, and `glEnd`; `WorldMapVBOs` calls `glVertexPointer`; and `Core`/`RenderTarget` call attribute stack APIs. These helpers may run at different times. This establishes a compatibility-profile requirement for the renderer as a whole; it does not prove each call is on the first menu frame.

The media shader directory contains shader versions 110, 120, 140, 150, 330, 400 and 430. The 430 instancing/skinning sources use SSBO syntax. The exact startup shader set was not statically proven, so treating GL 4.3 as a *first-window* minimum would overstate the evidence. It is the appropriate full-renderer target until a runtime shader trace shows otherwise.

## OpenCE and ps4-kit source/revision reconciliation

### OpenCE-PS4 candidate

- Inspected project revision: `dcf1b836085829999a004afef86bb3c45d361642`.
- `patches/mesa-opence.patch` introduces `src/gallium/frontends/ps4/ps4_gl.c/.h`, hooks Zink to an application-provided `vkGetInstanceProcAddr`, adds headless Kopper surface handling, and has a PS4 GL frontend. The patch describes this as a Zink GL frontend with PS4 VideoOut presentation.
- `ps4_gl.c::ps4gl_create_context()` chooses GLES2 when `es=true`, and otherwise requests a desktop profile. At the inspected source, non-ES selects `API_OPENGL_CORE`. The Orbisboid overlay changes that one value to `API_OPENGL_COMPAT`.
- `port/ps4_vk_wsi.cpp` is the matching OpenCE WSI route. The adapter’s `orbis_zink_opence_wsi.cpp` calls `opence::ps4::vk_get_instance_proc_addr()`, and the Makefile asks for OpenCE frontend and WSI headers. Pairing it with OpenCE’s corresponding Mesa/RADV build is coherent in principle.
- Critical reproducibility gap: OpenCE’s `scripts/build-mesa.sh` clones a local SSBU Mesa tree and checks out `origin/ps4`; the inspected Orbisboid notes confirm no immutable Mesa base SHA is recorded. The OpenCE project commit pins its patches, not the underlying Mesa commit. This must be resolved before a reproducible build.
- OpenCE’s public build description demonstrates its application using GLES through Zink. That is evidence for a PS4 Zink/VideoOut path, not for desktop GL 4.3 compatibility or PZ behavior.

### ps4-kit candidate

- Inspected project revision: `9c4db0d987978a6f8220df19c1b2b7f4ca25ffb1`.
- `gpu/build-mesa.sh` identifies Mesa 26.0.8 plus the kit’s own PS4 patch series, including RADV’s GNM-facing DRM shim and PS4 workarounds. `gpu/ps4_vk_wsi.*` presents through VideoOut; `ps4-kit.cmake::ps4_kit_link_mesa()` links the corresponding Mesa/RADV archives.
- The project README describes RADV on GNM and a VideoOut swapchain; it does not establish Zink OpenGL 4.3 compatibility-profile coverage for PZ. No PS4 runtime capability dump for the specific build/device was available in this audit.

### Do not combine the stacks

OpenCE and ps4-kit both build and statically link their own Mesa/RADV archive sets. Their WSI and private Mesa headers are tied to their respective Mesa source revisions. Linking both into one application risks duplicate Mesa/RADV symbols and internal ABI conflicts. A Vulkan proc-address callback is a public boundary, but it does not make two differently built Mesa internals interchangeable. Choose one complete Mesa + Zink + RADV + VideoOut WSI build.

The current Orbisboid adapter is aligned with the OpenCE frontend/WSI in its Makefile and `orbis_zink_opence_wsi.cpp`. The comment at `graphics/orbis-zink/src/orbis_zink_backend.c:22-24` still says ps4-kit supplies the WSI; that comment is stale relative to the actual OpenCE provider source. No code was changed here.

## Vulkan/RADV/Zink capability matrix

Mesa’s Zink documentation describes OpenGL support as conditional on the Vulkan driver’s features, extensions, limits and format capabilities. It provides `zink_check_requirements` as the way to check a concrete built driver. A reported Vulkan version or successful device creation is not sufficient.

| Zink GL level | Documented Vulkan requirements relevant to the level | PS4 status in this project |
|---|---|---|
| GL 3.0 | Transform feedback and conditional-rendering extensions, depth/stencil and packed vertex/color format support | UNKNOWN for the selected PS4 build |
| GL 3.1–3.3 | Descriptor sampler/UBO limits; depth clamp, geometry/tessellation-related features; dual-source blend, timestamp capability, vertex attribute divisor and packed vertex formats | UNKNOWN |
| GL 4.0–4.2 | Sample-rate shading, tessellation, cube arrays, maintenance2; multi-viewport and image limits; 3D-image view, storage-image/atomic features, shader draw parameters | UNKNOWN |
| GL 4.3 | `robustBufferAccess`; robust image access through robustness2 or core equivalent; `maxPerStageDescriptorUniformBuffers >= 15`; `maxComputeWorkGroupInvocations >= 1024`; required sampled image formats including R8/RGBA and R16 families | UNKNOWN |
| Compatibility profile | Mesa Zink has compatibility-context support upstream; the PS4 frontend currently selects core unless the Orbisboid patch is applied | IMPLEMENTED_IN_SOURCE only as a profile request; PS4 rendering behavior UNKNOWN |
| VideoOut presentation | OpenCE patch adds a headless surface/Kopper path and its WSI uses VideoOut; ps4-kit has a separate VideoOut WSI | IMPLEMENTED_IN_SOURCE in each project, but not linked/tested with Orbisboid |

These GL 4.3 requirements are cumulative: satisfying the final row alone is not enough. The 3.0–4.2 requirements and formats also apply. The available public project descriptions name Mesa/RADV and VideoOut but do not publish the actual `VkPhysicalDeviceFeatures`, extension list, limits and format support from the exact candidate build on this CUH-2216A. Every listed capability remains **UNKNOWN** until measured on the target stack.

The PS4 uses AMD GCN 1.1/Liverpool and the projects contain a RADV-on-GNM implementation. This makes hardware acceleration technically plausible; it does not prove that every required Vulkan feature is exposed through the PS4 kernel/system interfaces or implemented in the userland driver. Memory budget, synchronization correctness, format support, shader compiler behavior, and Zink’s GL dispatch on the PS4 remain unmeasured.

## Compatibility-profile analysis

The OpenCE PS4 frontend’s source currently maps desktop requests to `API_OPENGL_CORE`; the local patch changes it to `API_OPENGL_COMPAT`. Mesa’s state tracker/Zink can support compatibility contexts, so the direction is technically reasonable. However, the patch does only this:

```diff
- attribs.profile = es ? API_OPENGLES2 : API_OPENGL_CORE;
+ attribs.profile = es ? API_OPENGLES2 : API_OPENGL_COMPAT;
```

It does not add missing GL entry points, emulate absent fixed-function behavior, establish GLSL 4.30, or add Vulkan capabilities. Successful patch application or compilation proves only that the frontend requests the compatibility profile. Runtime GL version/profile strings, extensions, shader compilation, and the PZ call set still need target evidence.

## LWJGL/GLFW integration gap

The current Orbisboid Zink interface provides create/make-current/swap/proc-address/swap-interval operations. It does not implement GLFW’s platform ABI and does not provide GLFW monitor enumeration, event queues, keyboard/mouse/gamepad callbacks, window state, cursor, clipboard, or native library exports expected by the game’s LWJGL build. Its Mesa frontend is a fixed VideoOut drawable rather than a desktop window manager.

The smallest coherent integration is an Orbis GLFW platform backend built into the **exact LWJGL native source revision matching the bundled 3.4.1 Java classes**, or a controlled PZ/LWJGLx adaptation that replaces all required GLFW call sites. The backend needs at minimum:

1. Orbis platform detection in LWJGLx without OS spoofing.
2. GLFW init/termination, one fixed-resolution fullscreen monitor/video-mode description, window create/show/size, event polling/waiting and callbacks.
3. Context create/current/unbind and a well-defined render-thread ownership policy.
4. `glfwGetProcAddress` routed to Mesa `ps4gl_get_proc_address`, then LWJGL `GL.createCapabilities()` using those pointers.
5. Swap interval and swap routing to the same Mesa context/VideoOut surface.
6. Controller/input translation through a PS4 API (OpenOrbis controller facilities or SDL2 if its PS4 controller integration is retained), while safely stubbing desktop-only window features such as resizing/cursor/clipboard where the game does not require them.
7. Logging and explicit checks of GL version, profile, extensions, limits, and shader compile/link errors.

There is no exact LWJGL 3.4.1 native source checkout or revision recorded in this repository, so the matching GLFW/native JNI source and generated binding ABI remain a build-input blocker. Replacing only `org.lwjglx.opengl.Display` is risky because the game also references GLFW classes directly for window images/callback behavior and LWJGL’s native function tables.

## Other startup blockers adjacent to graphics

- **JAssImp:** `MainScreenState.main()` invokes `JAssImpImporter.Init()` before the normal game loop. The shipped `natives/libjassimp64.so` is Linux ELF/GNU x86-64 and links glibc/libstdc++-style dependencies. It cannot be loaded as an Orbis PRX. Port the JNI wrapper/dependency to Orbis or prove an initialization bypass does not break the first menu.
- **Bullet:** `Bullet.init()` is also invoked on the entry path before the menu. `libPZBullet64.so` is Linux x86-64 with GNU runtime dependencies. A PS4-native wrapper or carefully tested deferred/disabled startup mode is required.
- **Audio:** FMOD Linux shared objects are present, but this audit did not establish that FMOD blocks window creation. An audio-off startup route could reduce first-window scope, then a PS4-native audio backend can be treated separately.
- **Game files/configuration:** The launcher’s JSON uses `natives/`, 3 GiB max heap, ZGC, Steam-related properties, and the main JAR. PS4 path mapping, runtime heap budget and non-Steam offline flow need review, but they do not replace the graphics/native startup work. `-Djava.awt.headless=true` does not provide GLFW or OpenGL.
- **Memory/performance:** Mesa/RADV/Zink, shader caches, VideoOut buffers, Java heap, native heaps and PZ assets share finite PS4 process memory. The game’s configured `-Xmx3072m` is a request, not a confirmed available budget. Zink shader translation and first-use pipeline compilation can add CPU time and memory; no Orbisboid PZ performance or memory profile exists. Use the hosted build path for Mesa; the Core 2 Duo development laptop is not a viable Mesa build host.

## Alternatives

| Option | PZ compatibility | Effort and risk | Verdict |
|---|---|---|---|
| **A. Mesa/Zink + one RADV/VideoOut stack** | Best fit for PZ’s Java LWJGL OpenGL calls and mixed compatibility/modern GL needs. Zink is a general GL-over-Vulkan implementation; exact PS4 level is unproven. | Large Mesa cross-build and native LWJGL/GLFW port; feature and memory gates; strongest path to preserve game renderer. | **Recommended, conditional on capability gate.** |
| **B. Custom OpenGL compatibility layer over GNM** | Must implement the observed GL fixed-function calls, shader pipeline, buffers, textures/FBOs, dispatch and synchronization; PZ uses GLSL and broad GL state. | Effectively a GL driver/translator project; much larger than the current adapter. | Not recommended. |
| **C. Piglet/EGL/GLES2** | Existing EGL foundation gives GLES2, while PZ uses compatibility APIs and GLSL 3.3/4.3 assets. | Requires a broad game renderer rewrite or a full GL compatibility translator above GLES2. | Not sufficient as-is; retain only as fallback/reference. |
| **D. Narrow compatibility shim translating only observed PZ GL calls** | Could work only if call/shader surface is exhaustively known and stable. Existing evidence already includes legacy immediate mode, matrix/client-array APIs, FBOs, modern attributes, and GLSL 4.30/SSBO paths. | State emulation, shader rewriting, mapping and testing workload approaches a custom renderer; risk of hidden paths/mods/options. | Not a shortcut; consider only if a controlled GL trace proves a very small first-screen subset. |

## Recommended architecture

1. **Select one coherent Mesa tree.** Prefer the OpenCE PS4 Zink frontend plus its matching RADV/VideoOut WSI for the current adapter, but first pin the exact Mesa base commit and patch sequence. Alternatively migrate the complete implementation to ps4-kit’s Mesa 26.0.8 plus its WSI. Do not mix archives or private headers across them.
2. **Gate on device capabilities before GLFW work.** Build the Mesa/Zink stack on hosted CI, run its requirement checker against the actual PS4 RADV device, and log Vulkan extensions/features/limits/formats. Confirm a compatibility context reports at least the needed profile/GLSL version and run a focused shader/API workload on-device. A standalone triangle alone is not proof of PZ launch, but it is a backend gate.
3. **Build the matching LWJGL Orbis GLFW backend.** Recover and pin the exact LWJGL native source revision matching game 3.4.1 Java bindings. Implement the minimal fullscreen VideoOut-backed platform surface, function lookup, events and controller input. Keep Mesa context and proc resolution within the same application and thread/context rules.
4. **Make PZ’s early native initialization viable.** Port JAssImp and Bullet JNI dependencies to Orbis or add a narrowly scoped, source-reviewed deferred initialization path. Do not try to load Linux `.so` files or rename them to `.prx`.
5. **Enter the game with conservative settings.** Start at 1080p or lower as appropriate, sound off initially, no unnecessary debug/ImGui paths, heap tuned only from measured available memory, and logs capturing startup stages and GL shader compile failures.

## First real Project Zomboid window milestone

This milestone is the **actual PZ startup path creating its GLFW window, making the Zink context current, and drawing the initial PZ menu frame**. It is not a separately coded graphics demo.

### Required implementation

- Explicit Orbis platform detection for LWJGLx; Linux platform selection remains untouched.
- Exact-version Orbis GLFW native implementation: fixed fullscreen monitor/window, callbacks/events, `glfwGetProcAddress`, context binding/unbinding, swap and controller input.
- A single pinned Mesa/Zink/RADV/VideoOut stack that reports compatibility OpenGL and passes Zink requirements for the needed GL level.
- Orbis JNI replacements for early JAssImp/Bullet initialization, or a validated adaptation that defers those in a mode that still reaches and renders the menu.
- Native and Java logs that identify `Display.init`, each native initializer, context creation, GL version/profile/GLSL, capability checks, shader compiles and the first menu frame.

### Success criteria and device procedure

1. Use a separate test build/package and preserve all currently working runner/diagnostic packages.
2. On PS4, launch PZ through `MainScreenState.main()` with the original game files unchanged; use a separate writable profile/cache directory.
3. Confirm the Orbis branch was selected and no Linux GLFW/OpenGL/Assimp/Bullet library was loaded.
4. Confirm native initialization either succeeds or is deliberately deferred, then log successful GLFW init, VideoOut-backed window creation, context current, GL vendor/renderer/version/profile/GLSL and extension list.
5. Confirm the initial display clear/swap and then a visible Project Zomboid menu frame; save screenshots/logs and confirm controller input reaches the menu.
6. Record shader compilation/link failures, Vulkan capability output, memory use, crashes and frame time. Do not call the milestone passed on ELF/PKG build success alone.

## Build and dependency requirements

No full Mesa build was run in this audit. A future hosted build needs:

- A pinned Mesa source base, all Orbis patch commits, exact OpenCE or ps4-kit WSI revision, and matching private headers.
- OpenOrbis cross toolchain; Mesa host tools including Meson, Ninja, Python modules, `glslangValidator` and any required generated shader tooling.
- One matching static Mesa GL dispatch + Gallium/Zink + RADV + Vulkan WSI archive closure, linked with the PS4 app/runtime and required system imports.
- Exact LWJGL 3.4.1 native source/bindings and an Orbis GLFW platform implementation; Java classes already in the game JAR do not supply a PS4 `libglfw`/`liblwjgl` binary.
- PS4-native JAssImp and Bullet JNI modules, or validated first-window bypasses.
- Package dependencies and memory settings derived from the actual linked ELF and PS4 module imports, not guessed from source names.

The OpenCE/ps4-kit documented Mesa workflows are multi-stage and large. Do not run them on the limited laptop; use a pinned hosted CI job once the source revisions and capability gate are specified.

## Blockers ordered by priority

1. **No proof of Zink GL 4.3 compatibility on the target RADV build.** All cumulative Vulkan 1.0–4.3 requirements and relevant formats need a runtime report; unknowns are fundamental to this route.
2. **OpenCE Mesa base is not immutably pinned.** The current script uses a local `origin/ps4` branch; this prevents reproducible build evidence.
3. **No LWJGL 3.4.1 Orbis GLFW/native ABI implementation.** The desktop platform detector, GLFW, context current/proc lookup/events/input path remain absent.
4. **Early game native dependencies.** JAssImp and Bullet are initialized from the main path and the installed libraries are Linux x86-64 GNU binaries.
5. **Resource and runtime behavior.** JVM heap, Mesa allocations, shader cache, WSI synchronization and PZ render-thread context behavior have not been profiled together.
6. **Initial menu’s exact GL subset is not traced dynamically.** Static evidence proves the broad renderer requirements, but not which 4.3 shaders/legacy helper calls execute before first menu display.

## Exact local source references

### Project Zomboid installation

- `/media/adam/7FF8-53A9/projectzomboid/ProjectZomboid64.json:1-18` — main class, classpath and VM args (`-Xmx3072m`, `-Djava.library.path=natives/`, ZGC and Steam properties).
- `/media/adam/7FF8-53A9/projectzomboid/projectzomboid.jar` — installed binary; `MainScreenState.main` calls `Display.init` at bytecode offset 28, JAssImp `Init` at 319, and `Bullet.init` at 550. `Core` bytecode calls `Display.create(PixelFormat)` at offsets 74/111 in the relevant display-init methods. `Display.init/create` bytecode was inspected directly with `javap -c -p`.
- `/media/adam/7FF8-53A9/projectzomboid/media/shaders/basicEffect_instanced.vert:1-20` and `basicEffect_instanced.frag:1-20` — GLSL 430 core instancing shaders.
- `/media/adam/7FF8-53A9/projectzomboid/media/shaders/util/instancing.glsl:1-18` and `util/skinning.glsl:1-18` — GLSL 430 and SSBO declarations.
- JAR bytecode references: `zombie.core.textures.TextureCombiner` (`glBegin`, `glVertex2d`, `glEnd`); `zombie.tileDepth.TileGeometry$Drawer` (`glMatrixMode`, `glBegin`, `glEnd`); `zombie.worldMap.WorldMapVBOs` (`glVertexPointer`); `zombie.core.Core` and `zombie.core.rendering.RenderTarget` (`glPushAttrib`/`glPopAttrib`, FBO use); `zombie.core.rendering.VBORenderer` (vertex attribute arrays/pointers and draw range elements). The source distribution is unavailable, so bytecode method/class references and offsets are used instead of Java source line numbers.
- `/media/adam/7FF8-53A9/projectzomboid/natives/libjassimp64.so`, `libPZBullet64.so`, `libfmodintegration64.so`, `libimgui-java64.so` — read-only ELF inspection confirmed GNU x86-64 and Linux shared-library dependencies, not Orbis PRXs.

### Orbisboid and upstream graphics source

- `graphics/orbis-zink/include/orbis_zink_backend.h:10-52` — single-window/context API and requested GL level is caller-configured; proc-address interface.
- `graphics/orbis-zink/src/orbis_zink_backend.c:22-27, 51-99, 102-133` — Vulkan hook, context/window creation, make-current, swap and proc lookup; no full GLFW backend or destroy API.
- `graphics/orbis-zink/src/orbis_zink_opence_wsi.cpp:1-9` — OpenCE WSI proc provider.
- `graphics/orbis-zink/Makefile:9-28, 33-42` — OpenCE frontend and WSI header pairing; archive-only build, not Mesa link.
- `graphics/orbis-zink/mesa-patches/0001-request-compatibility-profile.patch:4-21` — only the frontend profile selection changes.
- OpenCE commit [`dcf1b836`](https://github.com/iHaiDeeZ/OpenCE-PS4/tree/dcf1b836085829999a004afef86bb3c45d361642); patch [`patches/mesa-opence.patch`](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L3-L19) adds the PS4 GL frontend, and its context/profile implementation is shown around [lines 422–455](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L420-L455). Its Zink proc hook is around [lines 154–179](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/patches/mesa-opence.patch#L154-L179).
- OpenCE `scripts/build-mesa.sh` at that project revision checks out the local SSBU `origin/ps4` tree and applies the project patch; see [`scripts/build-mesa.sh`](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/scripts/build-mesa.sh#L7-L24). The sample `ps4/CMakeLists.txt` pairs Mesa headers, the PS4 frontend and `port/ps4_vk_wsi.cpp`; see [`ps4/CMakeLists.txt`](https://github.com/iHaiDeeZ/OpenCE-PS4/blob/dcf1b836085829999a004afef86bb3c45d361642/ps4/CMakeLists.txt#L20-L29).
- ps4-kit commit [`9c4db0d`](https://github.com/iHaiDeeZ/ps4-kit/tree/9c4db0d987978a6f8220df19c1b2b7f4ca25ffb1); [`gpu/build-mesa.sh`](https://github.com/iHaiDeeZ/ps4-kit/blob/9c4db0d987978a6f8220df19c1b2b7f4ca25ffb1/gpu/build-mesa.sh#L1-L25) identifies Mesa 26.0.8, the kit patch series, static RADV libraries and PS4-specific work.
- Mesa Zink official feature requirements: [OpenGL 3.0–4.2](https://docs.mesa3d.org/drivers/zink.html#opengl-3-0) and [OpenGL 4.3](https://docs.mesa3d.org/drivers/zink.html#opengl-4-3). The docs specify cumulative features, limits, extensions and formats; a concrete build should use `zink_check_requirements`.

## Final decision

**CONDITIONAL GO.** Mesa/Zink is technically aligned with PZ’s broad desktop OpenGL interface, and the PS4 projects provide source for RADV/GNM and VideoOut integration. The Orbisboid compatibility-profile change is a necessary request-level adjustment, not proof of a working renderer. Proceed only after pinning the OpenCE Mesa base (or selecting one fully pinned ps4-kit stack), collecting the actual PS4 Vulkan capability report against Zink’s cumulative 4.3 requirements, and proving compatibility-profile GL dispatch. If the device stack fails those requirements, reassess the game-version/shader target or a renderer rewrite; do not treat GLES2 or the current preliminary adapter as a substitute.
