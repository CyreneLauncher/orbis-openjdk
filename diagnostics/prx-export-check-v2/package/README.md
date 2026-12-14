# PRX export diagnostic v2 test package

Title ID: `PSPZ00003`

Content ID: `IV0000-PSPZ00003_00-PRXEXPORTV200001`

This package contains the v2 diagnostic only. It does not contain the JDK or
Project Zomboid. The diagnostic loads the already deployed PRX from:

```text
/data/orbisboid/java/runtime/jdk25/lib/server/libjvm.prx
```

It remains alive after logging the lookup results. Build with:

```sh
export OO_PS4_TOOLCHAIN=/home/adam/PS4Dev/OpenOrbis/PS4Toolchain
make TOOLCHAIN="$OO_PS4_TOOLCHAIN" -j1
```
