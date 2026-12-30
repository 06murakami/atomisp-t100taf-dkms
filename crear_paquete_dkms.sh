#!/bin/bash
# Crea atomisp-t100taf-dkms_1.1-1_all.deb en el Asus.
# El paquete lleva el CODIGO FUENTE ya parcheado, no el .ko:
# DKMS lo recompila solo con cada kernel nuevo.
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
SRC="${1:-$SCRIPT_DIR/src}"
PKG="atomisp-t100taf-dkms"
VER="1.1"
REL="1"
STAGE="$(mktemp -d)"
trap 'rm -rf "$STAGE"' EXIT

[ -f "$SRC/Makefile" ] || { echo "No encuentro $SRC/Makefile"; exit 1; }
grep -q '^obj-m += atomisp.o' "$SRC/Makefile" || { echo "El Makefile no lleva el parche obj-m"; exit 1; }

mkdir -p "$STAGE/DEBIAN" "$STAGE/usr/src/atomisp-t100taf-$VER" "$STAGE/etc/modprobe.d"

# Copiar fuentes limpias: sin .ko, .o ni artefactos de compilacion
cp -a "$SRC/." "$STAGE/usr/src/atomisp-t100taf-$VER/"
find "$STAGE/usr/src/atomisp-t100taf-$VER" \
  \( -name '*.ko' -o -name '*.o' -o -name '*.mod' -o -name '*.mod.c' \
     -o -name 'Module.symvers' -o -name 'modules.order' \
     -o -name '.*.cmd' -o -name '.tmp_versions' -o -name '*.orig' \) \
  -exec rm -rf {} + 2>/dev/null || true

cat > "$STAGE/usr/src/atomisp-t100taf-$VER/dkms.conf" <<'EOF'
PACKAGE_NAME="atomisp-t100taf"
PACKAGE_VERSION="1.1"
BUILT_MODULE_NAME[0]="atomisp"
BUILT_MODULE_LOCATION[0]="."
DEST_MODULE_LOCATION[0]="/updates/dkms"
BUILT_MODULE_NAME[1]="atomisp_gmin_platform"
BUILT_MODULE_LOCATION[1]="pci"
DEST_MODULE_LOCATION[1]="/updates/dkms"
MAKE="make -C /lib/modules/$kernelver/build M=$dkms_tree/$PACKAGE_NAME/$PACKAGE_VERSION/build modules -j2"
CLEAN="make -C /lib/modules/$kernelver/build M=$dkms_tree/$PACKAGE_NAME/$PACKAGE_VERSION/build clean"
AUTOINSTALL="yes"
EOF

# Que atomisp gane el enlace del ISP al arrancar, sin desenlazar a mano
cat > "$STAGE/etc/modprobe.d/atomisp-t100taf.conf" <<'EOF'
# Asus T100TAF: el ISP 00:03.0 lo gestiona atomisp, no el dummy de energia
blacklist intel_atomisp2_pm
EOF

cat > "$STAGE/DEBIAN/control" <<EOF
Package: $PKG
Version: $VER-$REL
Section: kernel
Priority: optional
Architecture: all
Depends: dkms, linux-headers-generic, linux-firmware-intel-graphics, build-essential
Maintainer: 06murakami
Description: Driver atomisp para la camara MT9M114 del Asus T100TAF (DKMS)
 Modulos atomisp y atomisp_gmin_platform compilados desde la fuente
 oficial Ubuntu 7.0.0 con parche de Makefile, ioctls privados desbloqueados y
 balance de blancos por defecto ajustado para MT9M114 (gr/gb=1.0, r=1.7, b=1.9).
 DKMS los recompila automaticamente con cada actualizacion de kernel.
 Requiere BIOS con ISP en modo Linux (setup_var_3 0x11a = 02).
EOF

cat > "$STAGE/DEBIAN/postinst" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "configure" ]; then
    dkms add -m atomisp-t100taf -v 1.1 2>/dev/null || true
    dkms build -m atomisp-t100taf -v 1.1
    dkms install -m atomisp-t100taf -v 1.1 --force
    depmod -a
fi
exit 0
EOF

cat > "$STAGE/DEBIAN/prerm" <<'EOF'
#!/bin/sh
set -e
if [ "$1" = "remove" ] || [ "$1" = "purge" ]; then
    dkms remove -m atomisp-t100taf -v 1.1 --all 2>/dev/null || true
fi
exit 0
EOF

chmod 755 "$STAGE" "$STAGE/DEBIAN" "$STAGE/DEBIAN/postinst" "$STAGE/DEBIAN/prerm"
chmod -R a+rX "$STAGE/usr" "$STAGE/etc"
dpkg-deb --root-owner-group --build "$STAGE" "$HOME/${PKG}_${VER}-${REL}_all.deb"
echo "Paquete creado: $HOME/${PKG}_${VER}-${REL}_all.deb"
ls -lh "$HOME/${PKG}_${VER}-${REL}_all.deb"
