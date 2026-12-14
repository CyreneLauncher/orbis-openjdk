TOOLCHAIN ?= /home/adam/PS4Dev/OpenOrbis/PS4Toolchain
JNI_INCLUDE ?= ../pz-class-load-runner/headers/src/java.base/share/native/include
JNI_MD_INCLUDE ?= ../pz-class-load-runner/headers/src/java.base/orbis/native/include
CC := clang
LD := ld.lld
CLANG_RESOURCE ?= $(shell $(CC) -print-resource-dir)/include
TARGET := x86_64-pc-freebsd12-elf
BUILD := build
ELF := $(BUILD)/pz-lwjgl-version-runner.elf
EBOOT := $(BUILD)/eboot.bin

CFLAGS := --target=$(TARGET) -fPIC -funwind-tables -nostdinc -isysroot $(TOOLCHAIN) \
	-isystem $(TOOLCHAIN)/include -isystem $(CLANG_RESOURCE) \
	-isystem $(JNI_INCLUDE) -isystem $(JNI_MD_INCLUDE) -Wall -Wextra -Werror -c
LDFLAGS := -m elf_x86_64 -pie --script $(TOOLCHAIN)/link.x --eh-frame-hdr \
	-L$(TOOLCHAIN)/lib -lc -lkernel $(TOOLCHAIN)/lib/crt1.o

.PHONY: all inspect
all: $(EBOOT)
$(BUILD):
	mkdir -p $@
$(BUILD)/main.o: src/main.c | $(BUILD)
	$(CC) $(CFLAGS) -o $@ $<
$(ELF): $(BUILD)/main.o
	$(LD) $(LDFLAGS) -o $@ $<
$(EBOOT): $(ELF)
	$(TOOLCHAIN)/bin/linux/create-fself -in=$< -out=$(BUILD)/pz-lwjgl-version-runner.oelf \
		--eboot $@ --paid 0x3800000000000011
inspect: $(ELF)
	file $(ELF) $(EBOOT)
	readelf -h $(ELF)
