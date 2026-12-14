# Project Zomboid Java class-loading diagnostic

This isolated diagnostic checks class loading for the Build 42-era game JAR.
It uses `Class.forName(name, false, loader)`, does not invoke game methods,
does not instantiate game classes, and does not request or load native
libraries. Reflection of declared method signatures is attempted separately;
the result is reported independently because reflection may resolve additional
types.

## Build

From the repository root, with the available Java 21 compiler:

```sh
make -C diagnostics/pz-class-load clean all
```

The source only names game classes as strings, so Java 21 compilation does not
compile against or alter game classes. `--release 17` keeps the diagnostic
bytecode runnable by Java 25.

Output:

```text
diagnostics/pz-class-load/build/pz-class-load-diagnostic.jar
```

## PS4 placement and classpath

Copy the diagnostic JAR to:

```text
/data/orbisboid/java/classload/pz-class-load-diagnostic.jar
```

The existing runner hardcodes both the smoke class name (`OrbisboidSmoke`) and
its JVM classpath. It cannot run this diagnostic JAR unchanged. Build an
isolated runner variant that passes this option in `JavaVMInitArgs.options`:

```text
-Djava.class.path=/data/orbisboid/java/classload/pz-class-load-diagnostic.jar:/data/orbisboid/projectzomboid/projectzomboid.jar
```

That is the JVM startup classpath: it must be a `JavaVMOption.optionString`
supplied to `JNI_CreateJavaVM`, not merely assigned later through
`System.setProperty`. In that variant, call `FindClass` for
`PzClassLoadDiagnostic`, resolve its `main([Ljava/lang/String;)V`, and invoke
that diagnostic entry point. Do not change the known-working runner package;
the variant must have separate build/package output and identity.

## Test and log

Run the isolated variant from the PS4 home screen. It writes and flushes:

```text
/data/orbisboid/logs/pz-class-load.log
```

Retrieve that file after closing the application. Each target has separate
`LOAD` and `REFLECTION` results, exception details, and root-cause details.

No PS4 run has been performed by this project step, so runtime results remain
unknown.
