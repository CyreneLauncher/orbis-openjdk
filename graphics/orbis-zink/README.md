# Orbis Zink desktop-GL integration foundation

This is a thin native bridge to the PS4 Zink frontend and matching VideoOut WSI
from [OpenCE-PS4](https://github.com/iHaiDeeZ/OpenCE-PS4). It does not contain
Mesa, RADV, Zink, GLFW, or copied third-party source.

## What it establishes

- Supplies Mesa's `zink_ps4_vk_get_instance_proc_addr` hook through OpenCE's
  matching `opence::ps4::vk_get_instance_proc_addr()` implementation.
- Calls the upstream PS4 frontend to initialize Zink, create one window and a
  desktop OpenGL context, make it current, swap buffers, and resolve GL entry
  points.
- Requests a desktop compatibility profile through the small Mesa overlay in
  `mesa-patches/0001-request-compatibility-profile.patch`.
- Requests GL 4.3 by default at the caller boundary because the inspected
  Project Zomboid Build 42 shaders include GLSL 430. The caller must check the
  actual GL/GLSL versions and extension set before enabling the game's renderer.

The Mesa overlay is necessary: current OpenCE PS4 frontend code selects
`API_OPENGL_CORE` for every non-ES context. The frontend API has no destroy
functions, so this adapter deliberately supports process-lifetime window and
context ownership only. It is not yet suitable for repeated context creation
or clean renderer teardown.

## External source/build requirements

The inspected OpenCE-PS4 integration is commit
`dcf1b836085829999a004afef86bb3c45d361642`. Its build script clones a local
SSBU Mesa checkout at `origin/ps4` without recording a Mesa commit SHA, then
applies `patches/mesa-opence.patch`; the Mesa base is therefore not yet pinned
reproducibly. OpenCE builds desktop OpenGL and Zink plus its PS4 frontend. Its
application links that Mesa tree's RADV archives and matching
`port/ps4_vk_wsi.cpp` as one stack. The OpenCE README's demonstrated game path
uses an OpenGL ES renderer, so it does not prove Project Zomboid desktop
compatibility-profile support or GL 4.3 on PS4.

ps4-kit is a separate candidate, inspected at commit
`9c4db0d987978a6f8220df19c1b2b7f4ca25ffb1`, with Mesa 26.0.8 RADV and its own
VideoOut WSI. Both projects link their own `libvulkan_radeon.a` and dependent
Mesa archives as whole archives. Linking both stacks into one ELF risks
duplicate RADV/Mesa definitions. Zink uses the public Vulkan proc-address ABI
at its WSI boundary, but the PS4 frontend, Zink, RADV, and internal Mesa headers
must come from one matching Mesa tree. This adapter is now paired with OpenCE's
WSI and does not link ps4-kit.

No Mesa or RADV source/build is currently present in this repository or the
local OpenOrbis tree. The bridge therefore has not been compiled or linked.
Build it only as part of the hosted Mesa integration job after those inputs are
pinned. The existing `graphics/orbis-egl` Piglet GLES2 backend remains intact
as a separate fallback; it is not used by this adapter.

## Build interface

After preparing the pinned external trees, compile the adapter with the same
OpenOrbis sysroot/toolchain as the application:

```sh
make -C graphics/orbis-zink \
  TOOLCHAIN="$OO_PS4_TOOLCHAIN" \
  CC=/usr/bin/clang AR=/usr/bin/llvm-ar \
  MESA_PS4_FRONTEND="/path/to/pinned/mesa/src/gallium/frontends/ps4" \
  OPENCE_PS4_PORT="/path/to/pinned/OpenCE/port" \
  -j1
```

The resulting archive is an integration input, not an ELF or package. Linking
the full Zink/RADV stack and compiling LWJGL's Orbis GLFW platform are separate
steps. This Makefile has not been run because its required external headers and
libraries are not available locally.

## Current GLFW/LWJGL boundary

The Java game uses the LWJGLx display layer, which calls GLFW for initialization,
monitor/display, window/context, proc lookup, swap, keyboard, and input. This
native bridge covers only GL context lifecycle and GL dispatch. The next
integration must either add an Orbis GLFW platform to the exact LWJGL native
source revision or replace the LWJGLx display calls with an Orbis Java/native
binding. The Linux GLFW `.so` cannot be used on Orbis.

PZ requires compatibility APIs including legacy immediate-mode/matrix calls
and game shaders up to GLSL 4.30. Mesa Zink's advertised GL level depends on
Vulkan device features/extensions. Neither this bridge nor the PS4 projects'
general Zink demonstration proves that PS4 RADV exposes PZ's complete required
GL/GLSL feature set.
