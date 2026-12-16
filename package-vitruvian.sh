#!/bin/sh
# Builds lmms-vitruvian_<version>_amd64.deb from a finished build (see Makefile notes in vitruvian/BUILDING.md).
# It installs the build into a staging folder, gives the program its icon, works out the libraries it needs and packs it.
set -e
cd "$(dirname "$0")"
src=$(pwd)
build=${BUILD:-$src/build}
ver=${VERSION_OVERRIDE:-1.3.0~git20261126-3}
vos=$(dpkg-query -W -f='${Version}' vos)
root=$(mktemp -d)
chmod 755 "$root"
DESTDIR="$root" cmake --install "$build" > /dev/null
app="$root/system/apps/LMMS"
rm -rf "$app/include"

# the icon: Tracker's large and mini icons from LMMS's own, as resources of the program (the postinst makes them attributes)
if [ -x vitruvian/seticon ]; then
	cp "$app/bin/lmms" "$root/lmms.icon"
	./vitruvian/seticon "$root/lmms.icon" cmake/linux/icons/128x128/apps/lmms.png
	resattr -r -o "$app/bin/lmms" "$root/lmms.icon"
	rm -f "$root/lmms.icon"
fi

# the libraries from the system that the program and its plugins ask for
find "$app" -type f \( -name 'lmms' -o -name '*.so*' -o -name 'RemoteZynAddSubFx' -o -name 'ZynAddSubFx*' \) > "$root/files.txt"
: > "$root/libs.txt"
while read -r f; do
	[ "$(head -c4 "$f" | tail -c3)" = "ELF" ] || continue
	LD_LIBRARY_PATH="$app/lib:$app/lib/lmms" ldd "$f" 2> /dev/null | sed -n 's/.*=> \(\/[^ ]*\).*/\1/p' >> "$root/libs.txt"
done < "$root/files.txt"
sort -u "$root/libs.txt" | while read -r l; do
	case "$l" in "$app"*) continue ;; esac
	dpkg -S "$(readlink -f "$l")" 2> /dev/null | grep -v '^diversion' | head -1 | cut -d: -f1
done | sort -u | grep -v -E '^(libc6|libgcc-s1|libstdc\+\+6|libm6)$' > "$root/pkgs.txt" || true
depends="vos (>= 0.7.0+git250), vos (<< 0.8~), libc6, libstdc++6, $(paste -sd, "$root/pkgs.txt" | sed 's/,/, /g')"
rm -f "$root/files.txt" "$root/libs.txt" "$root/pkgs.txt"

mkdir -p "$root/DEBIAN" "$root/usr/bin" "$root/system/data/deskbar/menu/Applications" "$root/usr/share/doc/lmms-vitruvian"
ln -s /system/apps/LMMS/bin/lmms "$root/usr/bin/lmms"
# the entry in the Deskbar's Applications menu (and so in the dock's drawer: it lists the program, not the folder)
ln -s /system/apps/LMMS/bin/lmms "$root/system/data/deskbar/menu/Applications/LMMS"
cp LICENSE.txt HAIKU.md "$root/usr/share/doc/lmms-vitruvian/"
cat > "$root/DEBIAN/postinst" <<'END'
#!/bin/sh
# a .deb carries no file attributes, and icons and signatures are looked up in them: copied from the resources
resattr -O -o /system/apps/LMMS/bin/lmms /system/apps/LMMS/bin/lmms || true
mimeset -f /system/apps/LMMS/bin/lmms || true
END
chmod 755 "$root/DEBIAN/postinst"
cat > "$root/DEBIAN/control" <<EOC
Package: lmms-vitruvian
Version: $ver
Architecture: amd64
Maintainer: ablyssx74 <noreply@users.noreply.github.com>
Depends: $depends
Conflicts: lmms
Replaces: lmms
Section: sound
Priority: optional
Description: LMMS 1.3, music production software, for Vitruvian
 LMMS from ablyssx74's fork (1.3.0 alpha, Qt 5): the usual LMMS with its instruments (ZynAddSubFx, SoundFont2 and GIG players,
 Sid, OPL, Lv2) and LADSPA effects. Without the Carla plugins and the Mallets instrument. Installed in /system/apps/LMMS.
EOC
dpkg-deb --root-owner-group --build "$root" "lmms-vitruvian_${ver}_amd64.deb"
