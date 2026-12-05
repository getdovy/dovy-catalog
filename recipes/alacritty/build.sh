cd alacritty-0.17.0
cargo build --release --locked
install -Dm755 target/release/alacritty "$DESTDIR/usr/bin/alacritty"
install -Dm644 extra/linux/Alacritty.desktop "$DESTDIR/usr/share/applications/Alacritty.desktop"
install -Dm644 extra/linux/org.alacritty.Alacritty.appdata.xml "$DESTDIR/usr/share/metainfo/org.alacritty.Alacritty.appdata.xml"
install -Dm644 extra/logo/alacritty-term.svg "$DESTDIR/usr/share/icons/hicolor/scalable/apps/Alacritty.svg"
for page in alacritty.1 alacritty-msg.1 alacritty.5 alacritty-bindings.5; do
	section=${page##*.}
	mkdir -p "$DESTDIR/usr/share/man/man$section"
	scdoc <"extra/man/$page.scd" | gzip -9n >"$DESTDIR/usr/share/man/man$section/$page.gz"
done
install -Dm644 extra/completions/alacritty.bash "$DESTDIR/usr/share/bash-completion/completions/alacritty"
install -Dm644 extra/completions/_alacritty "$DESTDIR/usr/share/zsh/vendor-completions/_alacritty"
install -Dm644 extra/completions/alacritty.fish "$DESTDIR/usr/share/fish/vendor_completions.d/alacritty.fish"
install -Dm644 LICENSE-APACHE "$DESTDIR/usr/share/doc/alacritty/copyright"
