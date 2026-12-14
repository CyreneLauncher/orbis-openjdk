# Build guide

## Host requirements

- Linux x86-64 with Make, Clang, LLD, Python 3, Java compiler/JAR tools, and the OpenOrbis PS4 toolchain.
- Set the toolchain path explicitly. Example:

```sh
export OO_PS4_TOOLCHAIN=/home/adam/PS4Dev/OpenOrbis/PS4Toolchain
export PATH="/usr/lib/llvm-18/bin:$OO_PS4_TOOLCHAIN/bin/linux:$PATH"
```

The exact installed paths can differ. The JDK runtime is not rebuilt by the commands below.

## JNI headers

The runner requires `jni.h` from JDK base revision `b33cb4d762011f1671fe2f07ec76515aa596fe65` and Orbis `jni_md.h` from `patches/25/0001-orbis-port.patch`. The workflow prepares these by running `python3 build.py prepare 25`, which shallow-fetches the pinned base and applies the checked patch. The patch SHA-256 is `2e2785e0417df4f91013a064e7d38fc703a7c2d0b58742898cc7e93a3e9bebfc`.

For the local class-load diagnostic build, the verified header copies are retained under `diagnostics/pz-class-load-runner/headers/`. Their source revision and Orbis patch are documented above. Do not substitute host Linux or another JDK's platform header.

## Main runner

Build the Java smoke JAR, native ELF, and FSELF:

```sh
make -C runner -j1 TOOLCHAIN="$OO_PS4_TOOLCHAIN" \
  JNI_INCLUDE="$PWD/work/jdk25u/src/java.base/share/native/include" \
  JNI_MD_INCLUDE="$PWD/work/jdk25u/src/java.base/orbis/native/include"
```

The successful CI build used Java 25 for compiling the smoke class and the pinned headers above. Package staging and PKG creation are separate:

```sh
make -C runner/package -j1 TOOLCHAIN="$OO_PS4_TOOLCHAIN"
```

PkgTool invocations use process-local `DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1` in the Makefile.

## Project Zomboid class-load diagnostic

Build its Java JAR with the locally available JDK 21 compiler targeting Java 17 bytecode:

```sh
make -C diagnostics/pz-class-load all
```

Build the diagnostic ELF and FSELF using its pinned JDK 25 headers:

```sh
make -C diagnostics/pz-class-load-runner -j1 TOOLCHAIN="$OO_PS4_TOOLCHAIN" \
  JNI_INCLUDE="$PWD/diagnostics/pz-class-load-runner/headers/src/java.base/share/native/include" \
  JNI_MD_INCLUDE="$PWD/diagnostics/pz-class-load-runner/headers/src/java.base/orbis/native/include"
```

Build its separate PKG:

```sh
make -C diagnostics/pz-class-load-runner/package -j1 TOOLCHAIN="$OO_PS4_TOOLCHAIN"
```

This package has Title ID `PSPZ00005`, Content ID `IV0000-PSPZ00005_00-PZCLASSLOAD00001`. Its local PKG passed OpenOrbis PkgTool validation. No deployment is automated.

## Runtime source preparation

`python3 build.py prepare 25` prepares patched source and headers only; it does not configure or compile OpenJDK. Do not run `configure`, `build`, or `export` unless intentionally resuming runtime development and after reviewing the resource requirements.
