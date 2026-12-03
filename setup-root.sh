#!/bin/sh
# Paso 1 (como root): paquetes y ajustes del sistema.  Uso: sh setup-root.sh TU_USUARIO
user=$1
[ "$(id -u)" = 0 ] || { echo "Ejecuta como root"; exit 1; }
id "$user" >/dev/null 2>&1 || { echo "Uso: sh setup-root.sh TU_USUARIO"; exit 1; }

PKGS="x11/xorg x11-wm/bspwm x11/sxhkd x11/polybar x11-wm/picom x11/rofi sysutils/dunst
x11/eww@x11 x11/clipcat x11/jgmenu x11/i3lock-color x11/alacritty x11/kitty
sysutils/yazi sysutils/eza textproc/bat textproc/ripgrep textproc/fzf textproc/jq
graphics/feh graphics/maim graphics/ImageMagick7 graphics/webp-pixbuf-loader
x11/xclip x11/xdo x11/xdotool x11/xsettingsd x11/xdpyinfo x11/xkill x11/xprop x11/xrandr
x11/xsetroot x11/xwininfo x11/xrdb x11/setxkbmap
x11-fm/thunar deskutils/xfce4-tumbler filesystems/gvfs filesystems/simple-mtpfs
www/firefox devel/geany editors/neovim www/npm devel/git ftp/curl
devel/xdg-user-dirs devel/xdg-utils graphics/zathura graphics/zathura-pdf-mupdf
audio/pulseaudio audio/pamixer audio/pavucontrol audio/freedesktop-sound-theme
audio/musicpd audio/musicpc audio/ncmpcpp multimedia/playerctl multimedia/mpv
multimedia/ffmpeg x11/xwinwrap accessibility/redshift
x11-wm/lxsession devel/dbus sysutils/polkit devel/libnotify x11-themes/papirus-icon-theme
shells/zsh shells/zsh-autosuggestions shells/zsh-syntax-highlighting shells/bash
lang/python3 devel/py-pygobject x11-toolkits/gtk30
textproc/gsed sysutils/coreutils misc/findutils sysutils/flock devel/xxhash
x11-fonts/nerd-fonts-jetbrainsmono x11-fonts/nerd-fonts-terminess
x11-fonts/nerd-fonts-ubuntumono x11-fonts/jetbrains-mono x11-fonts/inconsolata-ttf
devel/gmake devel/pkgconf graphics/imlib2 print/harfbuzz x11-fonts/libXft lang/rust"

pkg update || exit 1
failed=""
for p in $PKGS; do
    pkg install -y "$p" || failed="$failed $p"
done

# procfs: polybar-msg comprueba /proc/<pid>
grep -q '^proc[[:space:]]' /etc/fstab || echo 'proc /proc procfs rw 0 0' >> /etc/fstab
mount | grep -q ' /proc ' || mount /proc

sysrc dbus_enable=YES
service dbus start
# Sensor de temperatura (usa amdtemp en CPU AMD) y FUSE para Android
mod=coretemp
sysctl -n hw.model | grep -qi amd && mod=amdtemp
sysrc kld_list+=" $mod fusefs"
kldload -n $mod fusefs
grep -q '^vfs.usermount=1' /etc/sysctl.conf || echo 'vfs.usermount=1' >> /etc/sysctl.conf
sysctl vfs.usermount=1

# operator: apagar/suspender · video: GPU y brillo · wheel: wpa_cli
for g in operator video wheel; do pw groupmod "$g" -m "$user"; done
chsh -s /usr/local/bin/zsh "$user"

[ -n "$failed" ] && printf '\nPaquetes que NO se instalaron:%s\n' "$failed"
cat <<'MSG'

Pendiente a mano:
  1. Driver gráfico: pkg install drm-kmod  y  sysrc kld_list+=i915kms (Intel) o amdgpu (AMD).
     Nvidia: x11/nvidia-driver.
  2. WiFi desde el menú: en /etc/wpa_supplicant.conf añade
       ctrl_interface=/var/run/wpa_supplicant
       ctrl_interface_group=wheel
       update_config=1
  3. wheel permite usar su/sudo; si no quieres eso, usa otro grupo en ctrl_interface_group.
  4. Reinicia y luego, como usuario: sh install.sh
MSG
