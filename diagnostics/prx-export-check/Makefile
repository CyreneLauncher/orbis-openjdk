TITLE       := Orbisboid JDK 25 PRX Export Check
VERSION     := 0.1.0
TITLE_ID    := PSPZ00002
CONTENT_ID  := IV0000-PSPZ00002_00-PRXEXPORTCHECK01

TOOLCHAIN   ?= /home/adam/PS4Dev/OpenOrbis/PS4Toolchain
CC          := clang
LD          := ld.lld
TARGET      := x86_64-pc-freebsd12-elf
BUILD       := build
ELF         := $(BUILD)/prx-export-check.elf
EBOOT       := $(BUILD)/eboot.bin

CFLAGS      := --target=$(TARGET) -fPIC -funwind-tables -isysroot $(TOOLCHAIN) \
               -isystem $(TOOLCHAIN)/include -Wall -Wextra -Werror -c
LDFLAGS     := -m elf_x86_64 -pie --script $(TOOLCHAIN)/link.x --eh-frame-hdr \
               -L$(TOOLCHAIN)/lib -lc -lkernel $(TOOLCHAIN)/lib/crt1.o

.PHONY: all clean inspect

all: $(EBOOT)

$(BUILD):
	mkdir -p $@

$(BUILD)/main.o: src/main.c | $(BUILD)
	$(CC) $(CFLAGS) -o $@ $<

$(ELF): $(BUILD)/main.o
	$(LD) $(LDFLAGS) -o $@ $<

$(EBOOT): $(ELF)
	$(TOOLCHAIN)/bin/linux/create-fself -in=$< -out=$(BUILD)/prx-export-check.oelf \
		--eboot $@ --paid 0x3800000000000011

inspect: $(ELF)
	file $(ELF)
	readelf -h $(ELF)

clean:
	rm -rf $(BUILD)
