cd sway-1.12
# Debian's own patches: its default config, zsh completions path.
while read -r p; do patch -p1 <"../debian/patches/$p"; done <../debian/patches/series
# wlroots 0.20 and the two libraries Debian 13 and its backports
# have too old, built in: nothing of theirs is installed.
mkdir -p subprojects
for d in wlroots-0.20.2 libdrm-2.4.134 pixman-0.46.4; do
	ln -s "../../$d" "subprojects/${d%-*}"
done
eval "$(DEB_BUILD_MAINT_OPTIONS=hardening=+all DEB_CFLAGS_MAINT_APPEND=-Wno-error=deprecated-declarations dpkg-buildflags --export=sh)"
meson setup build --prefix=/usr --sysconfdir=/etc --libexecdir=lib --buildtype=plain \
	--wrap-mode=nodownload --default-library=static \
	--force-fallback-for=wlroots-0.20,libdrm,pixman-1 \
	-Ddefault-wallpaper=false -Dsd-bus-provider=libsystemd -Dtray=enabled -Dgdk-pixbuf=enabled -Dman-pages=enabled \
	-Dwlroots:backends=drm,libinput,x11 -Dwlroots:xwayland=enabled -Dwlroots:examples=false \
	-Dlibdrm:intel=disabled -Dlibdrm:radeon=disabled -Dlibdrm:amdgpu=disabled -Dlibdrm:nouveau=disabled \
	-Dlibdrm:vmwgfx=disabled -Dlibdrm:tests=false -Dlibdrm:man-pages=disabled -Dlibdrm:valgrind=disabled \
	-Dpixman:tests=disabled -Dpixman:demos=disabled -Dpixman:gtk=disabled -Dpixman:libpng=disabled
meson compile -C build
meson install -C build --skip-subprojects --strip --destdir "$DESTDIR"
# Debian's session setup, as its sway package has it.
install -Dm644 ../debian/config.d/50-systemd-user.conf "$DESTDIR/etc/sway/config.d/50-systemd-user.conf"
install -Dm644 ../debian/sway-portals.conf "$DESTDIR/usr/share/xdg-desktop-portal/sway-portals.conf"
# Debian's copyright for sway, then the licences of what is built in.
c="$DESTDIR/usr/share/doc/sway/copyright"
install -Dm644 ../debian/copyright "$c"
for f in wlroots-0.20.2/LICENSE pixman-0.46.4/COPYING; do
	printf '\nBuilt in: %s\n\n' "${f%%/*}" >>"$c"
	cat "../$f" >>"$c"
done
printf '\nBuilt in: libdrm-2.4.134\n\n' >>"$c"
sed -n '/Copyright 1999/,/DEALINGS IN THE SOFTWARE/p' ../libdrm-2.4.134/xf86drm.h | sed 's/^ \* \{0,1\}//' >>"$c"
