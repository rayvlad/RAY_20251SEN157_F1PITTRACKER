# Hotel Reservation and Management System (C + GTK 3)

## Files
| File | Purpose |
|---|---|
| `hotel.h` | data types (structs, enums) and the logic API |
| `hotel_logic.c` | all business rules, billing, report, file storage (no GUI code) |
| `hotel_gui.c` | GTK 3 windows, tables, dialogs, event handlers, `main()` |
| `test_logic.c` | 71 automated tests of the logic layer (`make test`) |
| `shots.c` | developer tool that produced the report screenshots |
| `sample_data/` | demo data: copy into the data folder to see a populated hotel |
| `Makefile`, `build_windows.sh`, `installer.iss` | build / packaging |

## Build and run on Linux (Ubuntu / Debian)
    sudo apt install build-essential libgtk-3-dev pkg-config
    make
    ./hotel

## Build the Windows .exe and installer
1. Install MSYS2 (https://www.msys2.org), open the **MSYS2 MINGW64** shell.
2. `pacman -S --needed mingw-w64-x86_64-gcc mingw-w64-x86_64-gtk3 mingw-w64-x86_64-pkg-config make`
3. `bash build_windows.sh`  -> creates `dist/` (hotel.exe + all required DLLs).
4. Open `installer.iss` in Inno Setup and press Compile -> `HotelManagerSetup.exe`.

## Where the data is saved
Four text files (`rooms.txt`, `guests.txt`, `reservations.txt`, `history.txt`) in
`~/.local/share/HotelManager` (Linux) or `%LOCALAPPDATA%\HotelManager` (Windows).
The full path is always shown in the status bar. Set the environment variable
`HOTEL_DATA_DIR` to use another folder, e.g. `HOTEL_DATA_DIR=sample_data ./hotel`.
Data is saved after every operation and again when the window is closed.
A missing data file is not an error: the program starts with an empty hotel.

## Quick tour
Add rooms -> Register guests -> Make Reservation -> Check-In -> Check-Out (shows the bill, can be
saved to a text file). Select a row first and the ID boxes are pre-filled.
