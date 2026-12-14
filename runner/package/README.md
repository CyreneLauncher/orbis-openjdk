# Orbisboid Java runner test package

Title ID: `PSPZ00004`

The package contains only the runner `eboot.bin`, the Java smoke-test JAR,
standard OpenOrbis sample modules, and package metadata. It does not contain
the JDK runtime or Project Zomboid.

The runtime must already exist at `/data/orbisboid/java/runtime/jdk25/`.
The runner expects writable `/data/orbisboid/java/smoke/`,
`/data/orbisboid/java/tmp/`, and `/data/orbisboid/logs/` directories.
