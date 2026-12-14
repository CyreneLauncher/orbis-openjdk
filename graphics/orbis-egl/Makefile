TOOLCHAIN ?= /home/adam/PS4Dev/OpenOrbis/PS4Toolchain
CC ?= clang
AR ?= llvm-ar
TARGET ?= x86_64-pc-freebsd12-elf
BUILD_DIR ?= build
CLANG_RESOURCE ?= $(shell $(CC) -print-resource-dir)/include

CPPFLAGS := -Iinclude
CFLAGS := --target=$(TARGET) -fPIC -funwind-tables -nostdinc \
  -isysroot $(TOOLCHAIN) -isystem $(TOOLCHAIN)/include \
  -isystem $(CLANG_RESOURCE) -Wall -Wextra -Werror -O2
OBJECT := $(BUILD_DIR)/orbis_graphics.o
ARCHIVE := $(BUILD_DIR)/liborbis-graphics.a

.PHONY: all clean inspect
all: $(ARCHIVE)

$(BUILD_DIR):
	mkdir -p $@

$(OBJECT): src/orbis_graphics.c include/orbis_graphics.h | $(BUILD_DIR)
	$(CC) $(CPPFLAGS) $(CFLAGS) -c $< -o $@

$(ARCHIVE): $(OBJECT)
	$(AR) rcs $@ $<

inspect: $(ARCHIVE)
	file $(OBJECT) $(ARCHIVE)
	readelf -h $(OBJECT)

clean:
	rm -rf $(BUILD_DIR)
