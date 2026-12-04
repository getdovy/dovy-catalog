cd btop-1.4.8
make PREFIX=/usr
make install PREFIX=/usr
install -Dm644 LICENSE "$DESTDIR/usr/share/doc/btop/copyright"
