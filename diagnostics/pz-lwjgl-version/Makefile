JAVAC ?= javac
JAR ?= jar
BUILD := build
CLASSES := $(BUILD)/classes
JAR_FILE := $(BUILD)/pz-lwjgl-version-diagnostic.jar
SOURCE := src/PzLwjglVersionDiagnostic.java

.PHONY: all clean inspect
all: $(JAR_FILE)

$(JAR_FILE): $(SOURCE)
	mkdir -p $(CLASSES)
	$(JAVAC) --release 17 -Xlint:all -Werror -d $(CLASSES) $(SOURCE)
	$(JAR) --create --file $@ --main-class PzLwjglVersionDiagnostic -C $(CLASSES) .

inspect: $(JAR_FILE)
	$(JAR) --describe-module --file $(JAR_FILE)
	file $(JAR_FILE)

clean:
	rm -rf $(BUILD)
