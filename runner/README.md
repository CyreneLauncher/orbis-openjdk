# Orbisboid native Java 25 runner

This is an isolated PS4 ELF that loads the already-deployed JDK 25 PRX,
configures the Orbis runtime, creates one JVM using `JNI_VERSION_24`, and
invokes `OrbisboidSmoke.main`. It deliberately does not destroy the JVM,
unload the PRX, or return through the normal process-exit path.

Runtime paths expected on PS4:

```text
/data/orbisboid/java/runtime/jdk25/
/data/orbisboid/java/smoke/
/data/orbisboid/java/tmp/
/data/orbisboid/logs/
```

The test package places `orbisboid-smoke.jar` at `/app0/java/smoke/`. The
runner log is
`/data/orbisboid/logs/orbisboid-java-runner.log`; Java output is written to
`/data/orbisboid/logs/orbisboid-java-smoke.log`.

The native build must use the matching JDK 25 `jni.h` and `jni_md.h`; set
`JNI_INCLUDE` to that exact header directory. A JDK 17 header must not be used.

No PS4 deployment is performed by this project.
