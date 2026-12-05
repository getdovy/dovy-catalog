cd sway-1.12
# Debian's own patches: its default config, zsh completions path.
while read -r p; do patch -p1 <"../debian/patches/$p"; done <../debian/patches/series
# sway's common code takes only wayland-client's flags; a built-in
# wayland-client also needs its headers, made during the build.
sed -i 's/partial_dependency(compile_args: true)/partial_dependency(compile_args: true, includes: true, sources: true)/' common/meson.build
# The built-in xkbcommon has its own expand_path; sway's is renamed. A
# name both define fails the link, so no clash goes unnoticed.
grep -rlw expand_path common include sway swaybar swaynag | xargs sed -i 's/\bexpand_path\b/sway_expand_path/g'
# wlroots 0.20 and the libraries it needs newer than Debian 13's, built
# into sway: nothing of theirs is installed, the system keeps its own.
mkdir -p subprojects
for d in wlroots-0.20.2 libdrm-2.4.134 pixman-0.46.4 wayland-1.26.0 wayland-protocols-1.50 libxkbcommon-xkbcommon-1.13.1; do
	n=${d%-*}
	[ "$d" = libxkbcommon-xkbcommon-1.13.1 ] && n=libxkbcommon
	ln -s "../../$d" "subprojects/$n"
done
eval "$(DEB_BUILD_MAINT_OPTIONS=hardening=+all DEB_CFLAGS_MAINT_APPEND=-Wno-error=deprecated-declarations dpkg-buildflags --export=sh)"
meson setup build --prefix=/usr --sysconfdir=/etc --libexecdir=lib --buildtype=plain \
	--wrap-mode=nodownload --default-library=static \
	--force-fallback-for=wlroots-0.20,libdrm,pixman-1,wayland-server,wayland-client,wayland-cursor,wayland-egl,wayland-scanner,wayland-protocols,xkbcommon \
	-Ddefault-wallpaper=false -Dsd-bus-provider=libsystemd -Dtray=enabled -Dgdk-pixbuf=enabled -Dman-pages=enabled \
	-Dwlroots:backends=drm,libinput,x11 -Dwlroots:xwayland=enabled -Dwlroots:examples=false \
	-Dwayland:tests=false -Dwayland:documentation=false -Dwayland:dtd_validation=false \
	-Dwayland-protocols:tests=false \
	-Dpixman:tests=disabled -Dpixman:demos=disabled -Dpixman:gtk=disabled -Dpixman:libpng=disabled \
	-Dlibxkbcommon:enable-x11=false -Dlibxkbcommon:enable-docs=false -Dlibxkbcommon:enable-tools=false \
	-Dlibxkbcommon:enable-xkbregistry=false -Dlibxkbcommon:enable-wayland=false \
	-Dlibxkbcommon:xkb-config-root=/usr/share/X11/xkb -Dlibxkbcommon:x-locale-root=/usr/share/X11/locale
meson compile -C build
meson install -C build --skip-subprojects --strip --destdir "$DESTDIR"
# Debian's session setup, as its sway package has it.
install -Dm644 ../debian/config.d/50-systemd-user.conf "$DESTDIR/etc/sway/config.d/50-systemd-user.conf"
install -Dm644 ../debian/sway-portals.conf "$DESTDIR/usr/share/xdg-desktop-portal/sway-portals.conf"
# Debian's copyright for sway, then the licences of what is built in.
c="$DESTDIR/usr/share/doc/sway/copyright"
install -Dm644 ../debian/copyright "$c"
for f in wlroots-0.20.2/LICENSE pixman-0.46.4/COPYING wayland-1.26.0/COPYING libxkbcommon-xkbcommon-1.13.1/LICENSE; do
	printf '\nBuilt in: %s\n\n' "${f%%/*}" >>"$c"
	cat "../$f" >>"$c"
done
printf '\nBuilt in: libdrm-2.4.134\n\n' >>"$c"
sed -n '/Copyright 1999/,/DEALINGS IN THE SOFTWARE/p' ../libdrm-2.4.134/xf86drm.h | sed 's/^ \* \{0,1\}//' >>"$c"
