Hi! This is for all the nerds playing around with old devices instead of throwing them away and getting new ones! Enjoy!

¡Hola! Esto es para todos los frikis que trastean con aparatos viejos en vez de tirarlos y comprar unos nuevos. ¡Disfrutad!

# atomisp-t100taf-dkms

## Español

Cámara frontal MT9M114 del Asus Transformer Book T100TAF funcionando en Linux
moderno (probado en Ubuntu 26.04, kernel 7.0.0-56), empaquetada como DKMS
para sobrevivir a las actualizaciones de kernel.

### El problema

De fábrica, la BIOS expone el ISP Atom en modo Windows (B0D2F0) y Linux ni
siquiera ve el dispositivo PCI. Además, Ubuntu desactiva el driver
`atomisp` en su kernel. Resultado: no hay `/dev/video0` en ninguna distro.

### La solución, en dos pasos

#### 1. BIOS: ISP en modo Linux

Con un GRUB parcheado con `setup_var_3` (UEFI de 32 bits), en la variable
`Setup` de la BIOS 302:

```
setup_var_3 11a 02
```

`0x11a` es *ISP PCI Device Selection*: `01` = B0D2F0 (Windows, por defecto),
`02` = B0D3F0 (Linux). Verificar que lee `0x02`, apagar del todo (en frío,
desconectando el cargador unos 30 s) y arrancar. Debe aparecer:

```
00:03.0 Multimedia controller: Intel Atom Processor Z36xxx/Z37xxx Series Camera ISP [8086:0f38]
```

No tocar `0x6f`: es RC6 (Render Standby), no el ISP. Reversión:
`setup_var_3 11a 01` y apagado en frío.

#### 2. Driver DKMS

Este paquete instala las fuentes oficiales de `drivers/staging/media/atomisp`
(kernel 7.0.0) con un parche mínimo de Makefile de 3 líneas (compilar como
módulos externos, sin los sensores staging), y DKMS recompila
`atomisp.ko` + `atomisp_gmin_platform.ko` con cada kernel nuevo.

Dependencias: `dkms`, headers del kernel, `build-essential` y el firmware
`intel/ipu/shisp_2400b0_v21.bin` (paquete `linux-firmware-intel-graphics`
en Ubuntu, `firmware-intel-graphics` en Debian). El firmware no se incluye
en este paquete; lo aporta la distribución.

También instala blacklist de `intel_atomisp2_pm` para que `atomisp` enlace
el ISP al arrancar.

La versión **1.1** añade dos cosas sobre la 1.0:

- Balance de blancos por defecto ajustado para el MT9M114
  (`gr/gb=1.0`, `r=1.7`, `b=1.9`, parche en
  `pci/isp/kernels/wb/wb_1.0/ia_css_wb.host.c`). Sin él, la imagen sale con
  dominante verde porque no hay demonio AWB que corrija las ganancias
  neutras de fábrica. Es un balance fijo, no adaptativo.
- Ioctls privados de `atomisp` desbloqueados (el kernel 7.0 los desactiva
  devolviendo `-EINVAL`). Ojo: los controles estándar de V4L2 (balance de
  blancos, gamma, etc.) nunca se implementaron en este driver y siguen
  dando error 22; el ajuste va en los valores por defecto del driver.

El `.deb` es el artefacto principal: lleva el código fuente ya parcheado.
`crear_paquete_dkms.sh` regenera el paquete desde el árbol ya parcheado en
`~/atomisp-build/atomisp` de la máquina donde se preparó; no parchea una
fuente limpia desde cero.

### Instalación

```
sudo apt install ./atomisp-t100taf-dkms_1.1-1_all.deb
dkms status
```

Reiniciar y comprobar `lspci -k -s 00:03.0` (`Kernel driver in use:
atomisp-isp2`) y `/dev/video0`.

Formato útil: YU12 1280x960. El formato por defecto 1284x962 lleva padding
de stride que mpv/ffmpeg rechaza; fijarlo con
`v4l2-ctl -d /dev/video0 --set-fmt-video=width=1280,height=960,pixelformat=YU12`.

### Avisos

- Probado en una sola unidad T100TAF, solo cámara frontal. Sin garantías.
- Solo admite un programa usando la cámara a la vez; los primeros
  fotogramas pueden salir negros mientras el sensor se calienta.
- No recargar el driver en caliente: puede dejar el ISP sin `/dev/video0`
  hasta un apagado completo en frío.
- Tocar variables UEFI siempre tiene riesgo; tener copia del sistema antes.
- El código fuente es de la serie 7.0; un salto grande de kernel puede
  exigir actualizar la fuente del paquete.
- Licencia: GPL-2.0, como el código del kernel del que procede.

Y si alguien se atreve a ahondar más en el problema y mejorar la imagen, por favor, pásamelo y lo publicaremos. Por si alguien más profesional y más obsesivo que yo quiere afinar más la imagen.

Si esto te ha servido y quieres agradecerlo, mándame un correo y dime gracias: es suficiente. Así podré hacer un seguimiento de la gente que lo ha utilizado. Escríbeme a murakami06@protonmail.com

## English

MT9M114 front camera of the Asus Transformer Book T100TAF working on modern
Linux (tested on Ubuntu 26.04, kernel 7.0.0-56), packaged as DKMS so it
survives kernel updates.

### The problem

From the factory, the BIOS exposes the Atom ISP in Windows mode (B0D2F0) and
Linux does not even see the PCI device. Ubuntu also disables the `atomisp`
driver in its kernel. The result: there is no `/dev/video0` on any distro.

### The solution, in two steps

#### 1. BIOS: ISP in Linux mode

With a GRUB patched with `setup_var_3` (32-bit UEFI), in the `Setup`
variable of BIOS 302:

```
setup_var_3 11a 02
```

`0x11a` is *ISP PCI Device Selection*: `01` = B0D2F0 (Windows, the default),
`02` = B0D3F0 (Linux). Check that it reads `0x02`, shut down completely
(cold, unplugging the charger for about 30 s) and boot. This should appear:

```
00:03.0 Multimedia controller: Intel Atom Processor Z36xxx/Z37xxx Series Camera ISP [8086:0f38]
```

Do not touch `0x6f`: that is RC6 (Render Standby), not the ISP. To revert:
`setup_var_3 11a 01` and a cold shutdown.

#### 2. DKMS driver

This package installs the official sources from
`drivers/staging/media/atomisp` (kernel 7.0.0) with a minimal 3-line
Makefile patch (build as external modules, without the staging sensors),
and DKMS rebuilds `atomisp.ko` + `atomisp_gmin_platform.ko` with each new
kernel.

Dependencies: `dkms`, kernel headers, `build-essential` and the firmware
`intel/ipu/shisp_2400b0_v21.bin` (package `linux-firmware-intel-graphics`
on Ubuntu, `firmware-intel-graphics` on Debian). The firmware is not
included in this package; the distribution provides it.

It also installs a blacklist for `intel_atomisp2_pm` so that `atomisp`
binds to the ISP at boot.

Version **1.1** adds two things over 1.0:

- Default white balance adjusted for the MT9M114 (`gr/gb=1.0`, `r=1.7`,
  `b=1.9`, patch in `pci/isp/kernels/wb/wb_1.0/ia_css_wb.host.c`). Without
  it, the image has a green cast because there is no AWB daemon to correct
  the neutral factory gains. It is a fixed balance, not an adaptive one.
- Private `atomisp` ioctls unlocked (kernel 7.0 disables them by returning
  `-EINVAL`). Note: the standard V4L2 controls (white balance, gamma, etc.)
  were never implemented in this driver and still return error 22; the
  adjustment lives in the driver's default values.

The `.deb` is the main artefact: it carries the already-patched source
code. `crear_paquete_dkms.sh` regenerates the package from the
already-patched tree in `~/atomisp-build/atomisp` on the machine where it
was prepared; it does not patch a clean source tree from scratch.

### Installation

```
sudo apt install ./atomisp-t100taf-dkms_1.1-1_all.deb
dkms status
```

Reboot and check `lspci -k -s 00:03.0` (`Kernel driver in use:
atomisp-isp2`) and `/dev/video0`.

Useful format: YU12 1280x960. The default 1284x962 format has stride
padding that mpv/ffmpeg rejects; set it with
`v4l2-ctl -d /dev/video0 --set-fmt-video=width=1280,height=960,pixelformat=YU12`.

### Warnings

- Tested on a single T100TAF unit, front camera only. No guarantees.
- Only one program can use the camera at a time; the first frames may come
  out black while the sensor warms up.
- Do not reload the driver while running: it can leave the ISP without
  `/dev/video0` until a complete cold shutdown.
- Touching UEFI variables always carries risk; have a backup of the system
  beforehand.
- The source code is from the 7.0 series; a big kernel jump may require
  updating the package source.
- Licence: GPL-2.0, like the kernel code it comes from.

And if anyone dares to dig deeper into the problem and improve the image, please send it to me and we will publish it. In case someone more professional and more obsessive than me wants to fine-tune the image further.

If this helped you and you want to say thanks, just send me an email and say thank you: that's enough. That way I can keep track of the people who have used it. Write to me at murakami06@protonmail.com
