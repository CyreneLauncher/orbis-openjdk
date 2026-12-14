TITLE := Orbisboid LWJGL Version Initialization Diagnostic
VERSION := 0.1.0
TITLE_ID := PSPZ00006
CONTENT_ID := IV0000-PSPZ00006_00-PZLWJGLVER000001
TOOLCHAIN ?= /home/adam/PS4Dev/OpenOrbis/PS4Toolchain
PKGTOOL := $(TOOLCHAIN)/bin/linux/PkgTool.Core
GP4 := pz-lwjgl-version-runner.gp4
PKG := $(CONTENT_ID).pkg

.PHONY: all prepare sfo gp4 pkg
all: pkg
prepare:
	test -s ../build/eboot.bin
	test -s ../../pz-lwjgl-version/build/pz-lwjgl-version-diagnostic.jar
	mkdir -p sce_sys/about sce_module java/lwjgl-version
	cp ../build/eboot.bin eboot.bin
	cp ../../pz-lwjgl-version/build/pz-lwjgl-version-diagnostic.jar java/lwjgl-version/pz-lwjgl-version-diagnostic.jar
	cp $(TOOLCHAIN)/samples/hello_world/sce_module/libc.prx sce_module/libc.prx
	cp $(TOOLCHAIN)/samples/hello_world/sce_module/libSceFios2.prx sce_module/libSceFios2.prx
	cp $(TOOLCHAIN)/samples/hello_world/sce_sys/about/right.sprx sce_sys/about/right.sprx
	cp $(TOOLCHAIN)/samples/hello_world/sce_sys/icon0.png sce_sys/icon0.png
sfo: prepare
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_new sce_sys/param.sfo
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo APP_TYPE --type Integer --maxsize 4 --value 1
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo APP_VER --type Utf8 --maxsize 8 --value '$(VERSION)'
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo ATTRIBUTE --type Integer --maxsize 4 --value 0
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo CATEGORY --type Utf8 --maxsize 4 --value gd
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo CONTENT_ID --type Utf8 --maxsize 48 --value '$(CONTENT_ID)'
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo DOWNLOAD_DATA_SIZE --type Integer --maxsize 4 --value 0
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo SYSTEM_VER --type Integer --maxsize 4 --value 0
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo TITLE --type Utf8 --maxsize 128 --value '$(TITLE)'
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo TITLE_ID --type Utf8 --maxsize 12 --value '$(TITLE_ID)'
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) sfo_setentry sce_sys/param.sfo VERSION --type Utf8 --maxsize 8 --value '$(VERSION)'
gp4: sfo
	$(TOOLCHAIN)/bin/linux/create-gp4 -out $(GP4) --content-id=$(CONTENT_ID) --files \
		"eboot.bin sce_sys/param.sfo sce_sys/icon0.png sce_sys/about/right.sprx sce_module/libc.prx sce_module/libSceFios2.prx java/lwjgl-version/pz-lwjgl-version-diagnostic.jar"
	python3 add_gp4_dirs.py $(GP4)
pkg: gp4
	DOTNET_SYSTEM_GLOBALIZATION_INVARIANT=1 $(PKGTOOL) pkg_build $(GP4) .
