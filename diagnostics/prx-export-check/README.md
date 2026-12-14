# Orbisboid JDK 25 PRX export diagnostic

This isolated diagnostic loads the deployed JDK 25 `libjvm.prx` and performs
four `sceKernelDlsym` lookups. It never calls the resolved addresses, does not
configure the JVM, does not run PRX initializers, and does not call JNI.

The source includes the OpenOrbis declaration directly:

```c
#include <orbis/libkernel.h>
```

Build with:

```sh
export OO_PS4_TOOLCHAIN=/home/adam/PS4Dev/OpenOrbis/PS4Toolchain
export PATH="$OO_PS4_TOOLCHAIN/bin/linux:$PATH"
make -C diagnostics/prx-export-check TOOLCHAIN="$OO_PS4_TOOLCHAIN" -j1
```

The resulting `build/eboot.bin` is a standalone PS4 ELF payload. Deployment
and execution are intentionally not performed by this project step.

Expected PS4 log:

```text
/data/orbisboid/logs/prx-export-check.log
```
