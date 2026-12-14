# Orbisboid Project Zomboid class-load runner

This is an isolated PS4 runner variant. It creates its own ELF/FSELF and test
PKG under this directory. It does not alter the existing runner package.

Title ID: `PSPZ00005`
Content ID: `IV0000-PSPZ00005_00-PZCLASSLOAD00001`

The JNI startup classpath is passed in `JavaVMInitArgs.options` as:

```text
-Djava.class.path=/data/orbisboid/java/classload/pz-class-load-diagnostic.jar:/data/orbisboid/projectzomboid/projectzomboid.jar
```

The runner calls only `PzClassLoadDiagnostic.main`. That diagnostic uses
non-initializing `Class.forName` for its targets and does not call game methods.
Runner log: `/data/orbisboid/logs/pz-class-load-runner.log`
Diagnostic log: `/data/orbisboid/logs/pz-class-load.log`

Build with the pinned JDK 25 JNI headers, for example:

```sh
export OO_PS4_TOOLCHAIN=/home/adam/PS4Dev/OpenOrbis/PS4Toolchain
export PATH="/usr/lib/llvm-18/bin:$OO_PS4_TOOLCHAIN/bin/linux:$PATH"
make -C diagnostics/pz-class-load-runner -j1 \
  TOOLCHAIN="$OO_PS4_TOOLCHAIN" \
  JNI_INCLUDE="$PWD/work/jdk25u/src/java.base/share/native/include" \
  JNI_MD_INCLUDE="$PWD/work/jdk25u/src/java.base/orbis/native/include"
make -C diagnostics/pz-class-load-runner/package -j1 TOOLCHAIN="$OO_PS4_TOOLCHAIN"
```

Install the resulting PKG manually on the PS4. Copy the game JAR to
`/data/orbisboid/projectzomboid/projectzomboid.jar` and the separately built
diagnostic JAR to `/data/orbisboid/java/classload/pz-class-load-diagnostic.jar`.
Keep the deployed JDK at `/data/orbisboid/java/runtime/jdk25/`. Launch the app
from the PS4 home screen, then retrieve both logs after manually closing it.
The runner remains alive by design. No hardware test is implied by a successful
local build.
