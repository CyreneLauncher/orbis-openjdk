/*
 * Copyright (c) 2026, OpenOrbis contributors.
 * SPDX-License-Identifier: GPL-2.0-only WITH Classpath-exception-2.0
 */

#ifndef JAVA_BASE_ORBIS_MACHINE_ENDIAN_H
#define JAVA_BASE_ORBIS_MACHINE_ENDIAN_H

#include <endian.h>

#ifndef _LITTLE_ENDIAN
#define _LITTLE_ENDIAN 1234
#endif
#ifndef _BIG_ENDIAN
#define _BIG_ENDIAN 4321
#endif
#ifndef _PDP_ENDIAN
#define _PDP_ENDIAN 3412
#endif
#ifndef _BYTE_ORDER
#define _BYTE_ORDER __BYTE_ORDER
#endif

#endif // JAVA_BASE_ORBIS_MACHINE_ENDIAN_H
