TOOLCHAIN ?= /home/adam/PS4Dev/OpenOrbis/PS4Toolchain
JNI_INCLUDE ?= $(JAVA_HOME)/include
CC := clang
LD := ld.lld
JNI_MD_INCLUDE ?= $(JNI_INCLUDE)
EXTRA_CFLAGS ?=
CLANG_RESOURCE ?= $(shell $(CC) -print-resource-dir)/include
TARGET := x86_64-pc-freebsd12-elf
BUILD := build
ELF := $(BUILD)/orbisboid-java-runner.elf
EBOOT := $(BUILD)/eboot.bin
JAR := build/orbisboid-smoke.jar

CFLAGS := --target=$(TARGET) -fPIC -funwind-tables -nostdinc -isysroot $(TOOLCHAIN) \
  -isystem $(TOOLCHAIN)/include -isystem $(CLANG_RESOURCE) -isystem $(JNI_INCLUDE) \
  -isystem $(JNI_MD_INCLUDE) -Wall -Wextra -Werror $(EXTRA_CFLAGS) -c
LDFLAGS := -m elf_x86_64 -pie --script $(TOOLCHAIN)/link.x --eh-frame-hdr \
  -L$(TOOLCHAIN)/lib -lc -lkernel $(TOOLCHAIN)/lib/crt1.o

.PHONY: all java inspect clean
all: java $(EBOOT)
$(BUILD):
	mkdir -p $@
java: $(JAR)
$(JAR): smoke/OrbisboidSmoke.java | $(BUILD)
	javac --release 17 -d $(BUILD)/classes $<
	jar --create --file $@ -C $(BUILD)/classes .
$(BUILD)/main.o: src/main.c | $(BUILD)
	$(CC) $(CFLAGS) -o $@ $<
$(ELF): $(BUILD)/main.o
	$(LD) $(LDFLAGS) -o $@ $<
$(EBOOT): $(ELF)
	$(TOOLCHAIN)/bin/linux/create-fself -in=$< -out=$(BUILD)/orbisboid-java-runner.oelf \
	  --eboot $@ --paid 0x3800000000000011
inspect: $(ELF)
	file $(ELF)
	readelf -h $(ELF)
clean:
	rm -rf $(BUILD)
