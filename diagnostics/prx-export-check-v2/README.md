# Orbisboid JDK 25 PRX export diagnostic v2

This variant repeats the v1 PRX load and `sceKernelDlsym` checks, flushes the
log, and remains alive using the OpenOrbis `sceKernelSleep(uint32_t)` API. It
does not return from `main`, invoke JNI, configure the JVM, run initializers,
or unload the PRX.

Build:

```sh
export OO_PS4_TOOLCHAIN=/home/adam/PS4Dev/OpenOrbis/PS4Toolchain
export PATH="$OO_PS4_TOOLCHAIN/bin/linux:$PATH"
make -C diagnostics/prx-export-check-v2 TOOLCHAIN="$OO_PS4_TOOLCHAIN" -j1
```

Log:

```text
/data/orbisboid/logs/prx-export-check-v2.log
```
