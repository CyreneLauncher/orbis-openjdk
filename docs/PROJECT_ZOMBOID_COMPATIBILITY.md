# Project Zomboid compatibility notes

## Installation evidence

The inspected local Linux installation is Build 42 era and its `MainScreenState.VERSION` reports `RC 3`; an exact numeric Build 42 version was not established. `ProjectZomboid64.json` selects `zombie/gameStates/MainScreenState`, with `projectzomboid.jar` and `.` on the classpath. The configuration requests a 3 GB maximum heap, ZGC, native access, and an export of `jdk.internal.misc`.

`org.lwjgl.Version` reports LWJGL 3.4.1. The game JAR contains GLFW/OpenGL Java bindings plus Project Zomboid's `org.lwjglx` layer. The Java class-loading diagnostic targets `MainScreenState`, `GameServer`, and `org.lwjgl.Version` without class initialization. The user reports all three loaded and passed reflective inspection on PS4.

## Native inventory and blockers

Linux x86-64 libraries in `natives/` include Bink, Lighting, Bullet and BulletNoOpenGL, Clipper, PathFind, PopMan, XInitThreads, RakNet, ZNet JNI/NoSteam, FMOD core/Studio/integration, ImGui JNI, Assimp JNI, PZ executable JNI, and Steam API. `libpzexe_jni64.so` provides the `Java_zombie_pzexe_findJNI` and `Java_zombie_jsig_findJSIG` entry points. Several libraries depend on glibc and `ld-linux-x86-64.so.2`; XInitThreads depends on X11 libraries.

The installation also contains Android ARM64 variants. Neither Android ARM64 nor Linux x86-64 shared objects can be loaded by the PS4 Orbis runtime as-is. They use different CPU/OS ABIs, loaders, system libraries, and often platform services.

| Area | Current evidence | Work still needed |
|---|---|---|
| Java bytecode | Target classes reportedly load under Java 25 | Broader execution/API compatibility testing |
| LWJGL/GLFW | Java 3.4.1 classes exist | Orbis native adapter, context, input and presentation path |
| OpenGL | Java bindings reference OpenGL | Supported PS4 rendering path and extension coverage |
| Audio | FMOD Java/native integration is present | PS4 FMOD port or replacement |
| Video | Bink JNI libraries are present | PS4 compatible video path or graceful feature replacement |
| Physics/lighting/pathfinding | Native JNI libraries are present | Port/build Orbis modules with matching JNI behavior |
| Networking | RakNet and ZNet JNI plus Steam-specific library | Orbis socket adaptation and non-Steam mode verification |
| Steam | Steam API binary and `zomboid.steam=1` in client config | Standalone configuration or service replacement |
| Memory | Client requests `-Xmx3072m`; server requests 2 GB | Measure actual PS4 app budget and heap behavior |

The bundled Linux Azul Java 25.0.1 runtime is not the PS4 runtime. Orbisboid uses its separately built Java 25.0.4 runtime. `-XX:+UseZGC` in the game configuration must not be assumed supported; the Orbis build feature list excludes ZGC.

Full game launch remains unverified. A successful class load does not prove graphics initialization, native library loading, or game compatibility.
