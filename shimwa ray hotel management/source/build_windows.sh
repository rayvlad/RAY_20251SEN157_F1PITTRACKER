#!/bin/bash
# Run inside the MSYS2 "MINGW64" shell on Windows. Produces dist/ with hotel.exe and every DLL it needs.
#   pacman -S --needed mingw-w64-x86_64-gcc mingw-w64-x86_64-gtk3 mingw-w64-x86_64-pkg-config make
set -e
gcc -Wall -O2 hotel_gui.c hotel_logic.c -o hotel.exe -mwindows $(pkg-config --cflags --libs gtk+-3.0) -lm
rm -rf dist && mkdir -p dist/bin dist/share dist/lib
cp hotel.exe dist/bin/
# copy all DLLs that hotel.exe needs from the MinGW folder
ldd hotel.exe | awk '/mingw64/ {print $3}' | sort -u | xargs -I{} cp {} dist/bin/
# GTK runtime resources: icons, schemas, pixbuf loaders, themes
cp -r /mingw64/share/glib-2.0   dist/share/
cp -r /mingw64/share/icons      dist/share/
cp -r /mingw64/lib/gdk-pixbuf-2.0 dist/lib/
mkdir -p dist/share/themes && cp -r /mingw64/share/themes/Default dist/share/themes/ 2>/dev/null || true
cp -r sample_data dist/sample_data
echo "Done. Test with:  dist/bin/hotel.exe   then build the installer with Inno Setup (installer.iss)."
