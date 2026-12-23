SOURCES := $(wildcard src/*.asm)
HEADERS := $(wildcard include/*.inc)
OBJECTS := $(SOURCES:src/%.asm=build/%.o)
LIBRARY := build/libasmonly.a

all: $(LIBRARY)

$(LIBRARY): $(OBJECTS)
	rm -f $@
	ar rcs $@ $^

build/%.o: src/%.asm $(HEADERS) Makefile
	@mkdir -p $(@D)
	nasm -f elf64 -I include/ -o $@ $<

clean:
	rm -rf build

.PHONY: all clean
