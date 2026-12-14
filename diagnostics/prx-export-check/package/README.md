# PRX export diagnostic test package

Title ID: `PSPZ00002`

This package contains only the diagnostic `eboot.bin`, package metadata, and
the standard modules used by the validated OpenOrbis hello-world sample. It
does not contain Java, Project Zomboid, or `libjvm.prx`.

The diagnostic loads the already deployed runtime from:

```text
/data/orbisboid/java/runtime/jdk25/lib/server/libjvm.prx
```

Build from this directory:

```sh
export OO_PS4_TOOLCHAIN=/home/adam/PS4Dev/OpenOrbis/PS4Toolchain
export PATH="$OO_PS4_TOOLCHAIN/bin/linux:$PATH"
make TOOLCHAIN="$OO_PS4_TOOLCHAIN" -j1
```

The generated package remains in this directory. Do not install it until the
diagnostic package has been reviewed.
