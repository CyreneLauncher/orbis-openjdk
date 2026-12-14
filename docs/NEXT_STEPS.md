# Next steps

The complete stop point and decision gates are in [PROJECT_STATUS_AND_HANDOFF.md](PROJECT_STATUS_AND_HANDOFF.md). In order:

1. Publish reviewed source, diagnostics, graphics research, and handoff documentation while excluding generated packages, failed metadata, caches, and unclear personal files. Keep the manual workflow registration PR open and unmerged.
2. Resolve workflow registration and select an authorized runner that meets the recorded resource gate and security/cost requirements. Do not build Mesa on the development laptop.
3. Run the pinned hosted OpenCE/Mesa build once; retain full stage logs and provenance. A successful compile/link is still only a build milestone.
4. If the build succeeds, retrieve a PS4 Vulkan/Zink capability report and verify the actual GL version, profile, GLSL, extensions, required formats, and presentation path.
5. Only after that capability gate passes, implement the matching LWJGL/GLFW Orbis window/context/event path and attempt the real Project Zomboid first-window milestone.
6. Port, replace, or defer game-native integrations only when the actual startup path proves they are required. Do not load Linux `.so` files or attempt full gameplay prematurely.

Do not repeat the already confirmed Java VM smoke, JNI export lookup, non-initializing game class-load/reflection, or LWJGL Version test without a change that invalidates those results.
