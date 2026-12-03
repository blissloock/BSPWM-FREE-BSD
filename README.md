# gh0stzk/dotfiles en FreeBSD

Port sobre el commit `7d3247c`. **No se ha probado en un FreeBSD real.**

## Instalación

    tar -xzf gh0stzk-freebsd.tar.gz && cd gh0stzk-freebsd
    su -
    sh /ruta/a/gh0stzk-freebsd/setup-root.sh TU_USUARIO
    # configura el driver gráfico y WiFi (el script lo explica), reinicia
    sh install.sh        # como usuario
    startx

`~/.xinitrc` necesita: `XDG_RUNTIME_DIR`, `~/.local/bin` en el PATH y `exec dbus-launch --exit-with-session bspwm`.

## Qué cambia respecto a Arch

| Arch | FreeBSD |
|---|---|
| pacman / paru | pkg (el contador usa `pkg version`) |
| systemd (servicios y timer) | bspwmrc arranca mpd, pulseaudio y el contador |
| systemctl poweroff/reboot/suspend | `bin/power` (grupo operator) |
| brightnessctl | `backlight` |
| módulos de red, disco, batería y brillo de polybar | scripts con `bin/fbsd-status` |
| NetworkManager | menú rofi con `wpa_cli` |
| /proc y /sys | `sysctl` |
| herramientas GNU | enlaces en `~/.config/bspwm/gnu` (solo en la sesión) |
| paquetes de temas del autor | se extraen en `~/.local/share` |

## Funciona distinto o no funciona

- **Bluetooth**: sin soporte (no hay BlueZ). El icono de la barra se oculta.
- **Modo avión**: solo desconecta el WiFi.
- **Game Mode**: pausa picom y notificaciones; ya no cambia el governor de CPU.
- **Batería y brillo**: se pierden las animaciones y el icono según el nivel (barras polybar).
- **Memoria en la barra**: el parche de FreeBSD usa `hw.usermem`; la cifra es aproximada.
- **Actualizaciones**: lee el catálogo local. Para refrescarlo, en el crontab de root: `0 */6 * * * /usr/sbin/pkg update -q`. No incluye la base (`freebsd-update`).
- **WiFi**: la contraseña pasa como argumento a `wpa_cli` (visible un instante en `ps`).
- **Suspender**: depende de que tu hardware soporte S3.

## Si algo falla

    polybar -l info NOMBRE -c ~/.config/bspwm/bars/BARRA/config.ini
    tail ~/.xsession-errors

La barra de cada tema está en `rices/<tema>/theme-config.bash` (`main_bar`).
