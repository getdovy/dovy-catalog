(cd xwayland-satellite-0.8.3 && cargo build --release --locked)
cd niri-26.04
NIRI_BUILD_VERSION_STRING=26.04 cargo build --release --locked
install -Dsm755 target/release/niri "$DESTDIR/usr/bin/niri"
install -Dsm755 ../xwayland-satellite-0.8.3/target/release/xwayland-satellite "$DESTDIR/usr/bin/xwayland-satellite"
mkdir -p "$DESTDIR/usr/share/man/man1"
gzip -9n <../xwayland-satellite-0.8.3/xwayland-satellite.man >"$DESTDIR/usr/share/man/man1/xwayland-satellite.1.gz"
# The session, where upstream's packaging guide puts it.
install -Dm755 resources/niri-session "$DESTDIR/usr/bin/niri-session"
install -Dm644 resources/niri.desktop "$DESTDIR/usr/share/wayland-sessions/niri.desktop"
install -Dm644 -t "$DESTDIR/usr/lib/systemd/user" resources/niri.service resources/niri-shutdown.target
# Portals that work without GNOME; GNOME's shares the screen if installed.
grep -qx 'default=gnome;gtk;' resources/niri-portals.conf
sed -i 's/^default=gnome;gtk;$/default=gtk;\norg.freedesktop.impl.portal.ScreenCast=gnome;wlr;\norg.freedesktop.impl.portal.Screenshot=gnome;wlr;/' resources/niri-portals.conf
install -Dm644 resources/niri-portals.conf "$DESTDIR/usr/share/xdg-desktop-portal/niri-portals.conf"
for s in bash:bash-completion/completions/niri zsh:zsh/vendor-completions/_niri fish:fish/vendor_completions.d/niri.fish; do
	mkdir -p "$DESTDIR/usr/share/$(dirname "${s#*:}")"
	target/release/niri completions "${s%%:*}" >"$DESTDIR/usr/share/${s#*:}"
done
c="$DESTDIR/usr/share/doc/niri/copyright"
install -Dm644 LICENSE "$c"
printf '\nIncluded: xwayland-satellite-0.8.3\n\n' >>"$c"
cat ../xwayland-satellite-0.8.3/LICENSE >>"$c"
