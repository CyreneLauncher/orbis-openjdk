TOOLCHAIN ?= /home/adam/PS4Dev/OpenOrbis/PS4Toolchain
CC ?= clang
CXX ?= clang++
AR ?= llvm-ar
TARGET ?= x86_64-pc-freebsd12-elf
BUILD_DIR ?= build
CLANG_RESOURCE ?= $(shell $(CC) -print-resource-dir)/include

# Pair OpenCE's Mesa frontend with the matching OpenCE VideoOut WSI.
MESA_PS4_FRONTEND ?=
OPENCE_PS4_PORT ?=

CPPFLAGS := -Iinclude -I$(MESA_PS4_FRONTEND) -I$(OPENCE_PS4_PORT)
CFLAGS := --target=$(TARGET) -fPIC -funwind-tables -nostdinc \
  -isysroot $(TOOLCHAIN) -isystem $(TOOLCHAIN)/include \
  -isystem $(CLANG_RESOURCE) -Wall -Wextra -Werror -O2
OBJECT := $(BUILD_DIR)/orbis_zink_backend.o
WSI_OBJECT := $(BUILD_DIR)/orbis_zink_opence_wsi.o
ARCHIVE := $(BUILD_DIR)/liborbis-zink-backend.a

.PHONY: all check-inputs inspect
all: check-inputs $(ARCHIVE)

check-inputs:
	@test -n "$(MESA_PS4_FRONTEND)" -a -f "$(MESA_PS4_FRONTEND)/ps4_gl.h" || \
	  { echo "Set MESA_PS4_FRONTEND to the OpenCE Mesa PS4 frontend directory (ps4_gl.h required)" >&2; exit 2; }
	@test -n "$(OPENCE_PS4_PORT)" -a -f "$(OPENCE_PS4_PORT)/ps4_vk_wsi.h" || \
	  { echo "Set OPENCE_PS4_PORT to the matching OpenCE port directory (ps4_vk_wsi.h required)" >&2; exit 2; }

$(BUILD_DIR):
	mkdir -p $@

$(OBJECT): src/orbis_zink_backend.c include/orbis_zink_backend.h | $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

$(WSI_OBJECT): src/orbis_zink_opence_wsi.cpp | $(BUILD_DIR)
	$(CXX) --target=$(TARGET) -fPIC -nostdinc -isysroot $(TOOLCHAIN) \
	  -isystem $(TOOLCHAIN)/include -isystem $(CLANG_RESOURCE) \
	  -I$(OPENCE_PS4_PORT) -Wall -Wextra -Werror -O2 -std=c++20 -c $< -o $@

$(ARCHIVE): $(OBJECT) $(WSI_OBJECT)
	$(AR) rcs $@ $^

inspect: $(ARCHIVE)
	file $(OBJECT) $(ARCHIVE)
	readelf -h $(OBJECT)
