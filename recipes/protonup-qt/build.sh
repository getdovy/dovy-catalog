# Private folder: the vdf fork must not meet Debian's python3-vdf.
lib=/usr/lib/protonup-qt
# Outside Plasma the "system" theme forces Fusion and its own palette; keep the
# desktop's Qt style when one is set (qt6ct, Kvantum...).
sed -i "s/^        if not is_plasma:\$/        if not is_plasma and not (os.environ.get('QT_QPA_PLATFORMTHEME') or os.environ.get('QT_STYLE_OVERRIDE')):/" \
    ProtonUp-Qt-2.16.0/pupgui2/util.py
grep -q QT_QPA_PLATFORMTHEME ProtonUp-Qt-2.16.0/pupgui2/util.py
for d in vdf-4.0 steam-2.0.0-alpha1 inputs-0.5 ProtonUp-Qt-2.16.0; do
    python3 -m pip install --no-deps --no-build-isolation --no-index --break-system-packages \
        --target "$DESTDIR$lib" "./$d"
done
rm -rf "$DESTDIR$lib/bin"
install -d "$DESTDIR/usr/bin"
cat >"$DESTDIR/usr/bin/protonup-qt" <<SH
#!/bin/sh
exec python3 -c 'import sys; sys.path.insert(0, "$lib"); from pupgui2.pupgui2 import main; sys.exit(main())' "\$@"
SH
chmod 755 "$DESTDIR/usr/bin/protonup-qt"
# The desktop entry runs net.davidotek.pupgui2.
ln -s protonup-qt "$DESTDIR/usr/bin/net.davidotek.pupgui2"
cp -r ProtonUp-Qt-2.16.0/share "$DESTDIR/usr/"
