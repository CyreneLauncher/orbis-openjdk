# Orbis EGL/Piglet graphics foundation

This is a reusable native PS4 backend foundation for an EGL window surface
and an OpenGL ES 2.0 context through OpenOrbis Piglet. It is separate from the
working Java runner and all diagnostics. It does not patch the game JAR or
claim to implement GLFW or desktop OpenGL.

## What it currently provides

- Loads `libScePigletv2VSH.sprx` from the process sandbox's
  `/common/lib/` using the declared OpenOrbis `sceKernelLoadStartModule` API.
- Applies caller-visible Piglet memory settings, then initializes EGL,
  selects an ES2-capable window config, creates the `OrbisPglWindow` surface
  and ES2 context, and makes it current.
- Exposes buffer swap, `eglGetProcAddress`, basic GL string queries and
  orderly EGL context/surface teardown.
- Returns stage-specific error codes and EGL/loader error outputs.

It does not implement GLFW's event/window API, desktop OpenGL, GLX, a Java
native binding, an LWJGL function table, display/input events, or a game
render loop. The OpenOrbis SDK declarations and sample are the API basis:
`include/orbis/libkernel.h`, `include/orbis/Pigletv2VSH.h`,
`include/EGL/eglplatform.h`, and `samples/piglet/piglet/PigletApplication.cpp`.

## Build

With OpenOrbis installed:

```sh
make -C graphics/orbis-egl \
  TOOLCHAIN=/path/to/PS4Toolchain \
  CC=/path/to/clang \
  AR=/path/to/llvm-ar \
  -j1
```

The default toolchain path is the one used on the development machine.
Output is a PS4-targeted object and static archive under `build/`. The archive
is linked into a native application later; it is not a standalone ELF or PKG.
The final link must include the OpenOrbis Piglet/EGL import library and normal
PS4 application libraries, following the SDK's Piglet sample configuration.

## Runtime considerations

The 1920x1080 and shared-memory defaults mirror values used by the OpenOrbis
Piglet sample. They are adjustable and are not established as suitable for a
Java game process. The PS4 test must review memory allocation alongside the
JVM heap before using these defaults in a combined process.

The resulting context is GLES 2.0. This is useful as an Orbis EGL/surface
provider and for native GLES code, but it is not sufficient evidence for
Project Zomboid's desktop OpenGL calls. The direct next graphics dependency
is a desktop-GL-compatible implementation such as Mesa Zink over an Orbis
Vulkan driver, or an explicit Java/game renderer port to GLES. Neither route
is integrated here.
