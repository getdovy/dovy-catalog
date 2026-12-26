cd swayfx-0.6.2
# Debian's patches for sway 1.12, which swayfx 0.6.2 is: its default
# config, zsh completions path. They apply unchanged.
while read -r p; do patch -p1 <"../debian/patches/$p"; done <../debian/patches/series
# The login screen tells it apart from sway.
sed -i 's/^Name=Sway$/Name=SwayFX/' sway.desktop
# swayfx 0.6 moved the default mod key to Alt; back to the logo key, as in
# sway and Debian, so switching between the two keeps every key binding.
grep -qx 'set \$mod Mod1' config.in
sed -i 's/^set \$mod Mod1$/set $mod Mod4/' config.in
# scenefx keeps copies of two wlroots internals; built into one program
# the names clash, so its copies get their own.
(cd ../scenefx-0.5 && sed -i 's/\boutput_pending_\(resolution\|image_description\)\b/fx_&/g' \
	types/output/output.c types/scene/wlr_scene.c include/types/wlr_output.h)
# NVIDIA's GLES2 does not announce high-precision floats, so scenefx's
# shaders fall back to medium, too coarse for positions past 1024 pixels:
# rounded corners come out in steps. Its drivers do support them.
(cd ../scenefx-0.5/render/fx_renderer/shaders && \
	perl -0pi -e 's/#ifdef GL_FRAGMENT_PRECISION_HIGH\nprecision highp float;\n#else\nprecision mediump float;\n#endif/precision highp float;/g' *.frag && \
	! grep -l GL_FRAGMENT_PRECISION_HIGH *.frag)
# scenefx 0.5, wlroots 0.20 and the two libraries Debian 13 and its backports
# have too old, built in: nothing of theirs is installed.
mkdir -p subprojects
for d in scenefx-0.5 wlroots-0.20.2 libdrm-2.4.134 pixman-0.46.4; do
	ln -s "../../$d" "subprojects/${d%-*}"
done
eval "$(DEB_BUILD_MAINT_OPTIONS=hardening=+all DEB_CFLAGS_MAINT_APPEND=-Wno-error=deprecated-declarations dpkg-buildflags --export=sh)"
meson setup build --prefix=/usr --sysconfdir=/etc --libexecdir=lib --buildtype=plain \
	--wrap-mode=nodownload --default-library=static \
	--force-fallback-for=scenefx-0.5,wlroots-0.20,libdrm,pixman-1 \
	-Ddefault-wallpaper=false -Dsd-bus-provider=libsystemd -Dtray=enabled -Dgdk-pixbuf=enabled -Dman-pages=enabled \
	-Dscenefx:examples=false -Dscenefx:renderers=gles2 \
	-Dwlroots:backends=drm,libinput,x11 -Dwlroots:xwayland=enabled -Dwlroots:examples=false \
	-Dlibdrm:intel=disabled -Dlibdrm:radeon=disabled -Dlibdrm:amdgpu=disabled -Dlibdrm:nouveau=disabled \
	-Dlibdrm:vmwgfx=disabled -Dlibdrm:tests=false -Dlibdrm:man-pages=disabled -Dlibdrm:valgrind=disabled \
	-Dpixman:tests=disabled -Dpixman:demos=disabled -Dpixman:gtk=disabled -Dpixman:libpng=disabled
meson compile -C build
meson install -C build --skip-subprojects --strip --destdir "$DESTDIR"
# Debian's session setup, as its sway package has it.
install -Dm644 ../debian/config.d/50-systemd-user.conf "$DESTDIR/etc/sway/config.d/50-systemd-user.conf"
install -Dm644 ../debian/sway-portals.conf "$DESTDIR/usr/share/xdg-desktop-portal/sway-portals.conf"
# swayfx's licence, then those of what is built in.
c="$DESTDIR/usr/share/doc/swayfx/copyright"
install -Dm644 LICENSE "$c"
for f in scenefx-0.5/LICENSE wlroots-0.20.2/LICENSE pixman-0.46.4/COPYING; do
	printf '\nBuilt in: %s\n\n' "${f%%/*}" >>"$c"
	cat "../$f" >>"$c"
done
printf '\nBuilt in: libdrm-2.4.134\n\n' >>"$c"
sed -n '/Copyright 1999/,/DEALINGS IN THE SOFTWARE/p' ../libdrm-2.4.134/xf86drm.h | sed 's/^ \* \{0,1\}//' >>"$c"
