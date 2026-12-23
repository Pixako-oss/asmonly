SOURCES := $(wildcard src/*.asm)
OBJECTS := $(SOURCES:src/%.asm=build/%.o)
LIBRARY := build/libasmonly.a

all: $(LIBRARY)

$(LIBRARY): $(OBJECTS)
	rm -f $@
	ar rcs $@ $^

build/%.o: src/%.asm Makefile
	@mkdir -p $(@D)
	nasm -f elf64 -I include/ -MD $(@:.o=.d) -o $@ $<

clean:
	rm -rf build

-include $(OBJECTS:.o=.d)

.PHONY: all clean
