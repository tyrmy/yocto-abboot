CC ?= gcc
CFLAGS ?= -Wall -Wextra -O2
TARGET = boot-control
SOURCES = boot-control.c

all: $(TARGET)

$(TARGET): $(SOURCES)
	$(CC) $(CFLAGS) -o $@ $^

clean:
	rm -f $(TARGET)

.PHONY: all clean
