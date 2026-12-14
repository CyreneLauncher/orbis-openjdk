# LWJGL Version initialization probe

This isolated Java 17-bytecode diagnostic is intended to run on the existing
Orbis Java 25 runtime. It initializes only `org.lwjgl.Version` from the
Project Zomboid JAR and calls only `org.lwjgl.Version.getVersion()`.

It writes `/data/orbisboid/logs/pz-lwjgl-version.log`, including Java version,
startup path, the returned LWJGL version, final PASS/FAIL, and any exception
stack trace. It does not initialize Project Zomboid classes or invoke native
LWJGL entry points.

Build the small Java JAR:

```sh
make -C diagnostics/pz-lwjgl-version all
```

The separate native runner and package are planned under
`diagnostics/pz-lwjgl-version-runner/`, with Title ID `PSPZ00006` and Content
ID `IV0000-PSPZ00006_00-PZLWJGLVER000001`. They require the already retained
JDK 25 Orbis JNI headers and OpenOrbis toolchain. No build or PS4 execution has
been performed as part of preparing this source variant.
