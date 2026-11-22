# Hotel Reservation and Management System - build file (Linux / macOS / MSYS2)
CC      ?= gcc
CFLAGS  ?= -Wall -Wextra -Wno-format-truncation -Wno-unused-result -O2
GTK      = $(shell pkg-config --cflags --libs gtk+-3.0)

all: hotel

hotel: hotel_gui.c hotel_logic.c hotel.h
	$(CC) $(CFLAGS) hotel_gui.c hotel_logic.c -o hotel $(GTK) -lm

test: test_logic
	./test_logic

test_logic: test_logic.c hotel_logic.c hotel.h
	$(CC) $(CFLAGS) test_logic.c hotel_logic.c -o test_logic -lm

clean:
	rm -rf hotel test_logic shots test_data
