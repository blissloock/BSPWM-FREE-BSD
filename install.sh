#!/bin/sh
# Paso 2 (como usuario, NO root): descarga las dotfiles, aplica el port y las instala.
set -u
[ "$(id -u)" != 0 ] || { echo "No ejecutar como root"; exit 1; }
here=$(cd "$(dirname "$0")" && pwd)
commit=7d3247c
src="$HOME/.local/share/gh0stzk"
stamp=$(date +%Y%m%d-%H%M%S)
backup="$HOME/.RiceBackup/$stamp"
die() { echo "ERROR: $*" >&2; exit 1; }
for c in git gsed gmake fetch tar; do command -v $c >/dev/null || die "falta $c (¿corriste setup-root.sh?)"; done

[ -d "$src" ] && mv "$src" "${src}_$stamp"
git clone https://github.com/gh0stzk/dotfiles "$src" || die "no se pudo clonar"
git -C "$src" checkout -q "$commit" || die "no existe el commit $commit"
git -C "$src" apply "$here/freebsd.patch" || die "el parche no aplicó"

mkdir -p "$backup" "$HOME/.config" "$HOME/.local/share/zsh" "$HOME/.local/share/themes" "$HOME/.local/share/icons"
dirs="alacritty bspwm cava clipcat dunst geany ghostty gtk-3.0 jgmenu kitty mpd mpv ncmpcpp yazi zsh st zathura nvim"
for d in $dirs; do
    if [ "$d" = nvim ] && [ -d "$HOME/.config/nvim" ]; then
        echo "Conservo tu configuración de Neovim"; continue
    fi
    [ -e "$HOME/.config/$d" ] && mv "$HOME/.config/$d" "$backup/"
    cp -R "$src/config/$d" "$HOME/.config/"
done
for f in .icons .zshrc .gtkrc-2.0; do
    [ -e "$HOME/$f" ] && mv "$HOME/$f" "$backup/"
    cp -R "$src/home/$f" "$HOME/"
done
for d in applications asciiart fonts startup-page; do cp -R "$src/misc/$d" "$HOME/.local/share/"; done
cp -R "$src/misc/bin" "$HOME/.local/"

# Herramientas GNU con su nombre normal, solo para la sesión bspwm
mkdir -p "$HOME/.config/bspwm/gnu"
for t in sed stat date shuf nproc md5sum xargs; do
    ln -sf "/usr/local/bin/g$t" "$HOME/.config/bspwm/gnu/$t"
done

# Temas GTK, iconos y cursor del autor (solo datos, sirven igual en FreeBSD)
tmp=$(mktemp -d)
base=https://raw.githubusercontent.com/gh0stzk/pkgs/main/x86_64
for p in gtk-themes-1.0-1 cursor-qogirr-1.0-1 icons-beautyline-1.0-0 icons-candy-1.0-0 \
         icons-catppuccin-mocha-1.0-0 icons-dracula-1.0-0 icons-glassy-1.0-0 \
         icons-gruvbox-plus-dark-1.0-0 icons-hack-1.0-0 icons-luv-1.0-0 \
         icons-sweet-rainbow-1.0-0 icons-tokyo-night-1.0-0 icons-vimix-white-1.0-0 \
         icons-zafiro-1.0-0 icons-zafiro-purple-1.0-0; do
    f="gh0stzk-$p-any.pkg.tar.zst"
    mkdir -p "$tmp/x"
    if fetch -q -o "$tmp/$f" "$base/$f" && tar -xf "$tmp/$f" -C "$tmp/x"; then
        for k in themes icons; do
            [ -d "$tmp/x/usr/share/$k" ] && cp -R "$tmp/x/usr/share/$k/." "$HOME/.local/share/$k/"
        done
    else
        echo "AVISO: no se pudo instalar $f"
    fi
    rm -rf "$tmp/x" "$tmp/$f"
done

# st (versión del autor) compilado desde fuente
if git clone -q --depth=1 https://github.com/gh0stzk/st-terminal "$tmp/st" &&
   gmake -C "$tmp/st" X11INC=/usr/local/include X11LIB=/usr/local/lib; then
    mkdir -p "$HOME/.local/bin" && cp "$tmp/st/st" "$HOME/.local/bin/"
    tic -sx "$tmp/st/st.info" 2>/dev/null
else
    echo "AVISO: st no compiló; usa alacritty o kitty"
fi
rm -rf "$tmp"

# Plugins de zsh que no están en pkg
for r in Aloxaf/fzf-tab zsh-users/zsh-history-substring-search; do
    dest="$HOME/.local/share/zsh/${r#*/}"
    [ -d "$dest" ] || git clone -q --depth=1 "https://github.com/$r" "$dest"
done

# Selector de color (no está en ports)
command -v xcolor >/dev/null || cargo install --root "$HOME/.local" xcolor || echo "AVISO: xcolor no compiló"

# Tema de Firefox (opcional)
profile=$(find "$HOME/.mozilla/firefox" "$HOME/.config/mozilla/firefox" -maxdepth 1 -type d -name '*.default*' 2>/dev/null | head -n 1)
if [ -n "$profile" ]; then
    printf 'Instalar el tema de Firefox? [y/N] '; read -r yn
    if [ "$yn" = y ]; then
        [ -d "$profile/chrome" ] && mv "$profile/chrome" "$backup/"
        [ -f "$profile/user.js" ] && mv "$profile/user.js" "$backup/"
        cp -R "$src/misc/firefox/chrome" "$profile/"
        cp "$src/misc/firefox/user.js" "$profile/"
        gsed -i "s|/home/z0mbi3|$HOME|g" "$profile/user.js"
        gsed -i -e "0,/^[[:space:]]*name:/s|'.*'|'$USER'|" "$HOME/.local/share/startup-page/config.js"
    fi
fi

# En máquina virtual picom necesita xrender
if [ "$(sysctl -n kern.vm_guest)" != none ]; then
    gsed -i -e 's/backend = "glx"/backend = "xrender"/' -e 's/vsync = true/vsync = false/' \
        "$HOME/.config/bspwm/config/picom/picom.conf"
fi

if [ ! -e "$HOME/.xinitrc" ]; then
    cat > "$HOME/.xinitrc" <<'X'
export LANG=es_MX.UTF-8
export PATH="$HOME/.local/bin:$PATH"
export XDG_RUNTIME_DIR="/tmp/runtime-$(id -u)"
mkdir -p -m 700 "$XDG_RUNTIME_DIR"
exec dbus-launch --exit-with-session bspwm
X
else
    echo "Ya tienes ~/.xinitrc; revisa README-FreeBSD.md para ajustarlo"
fi

xdg-user-dirs-update
fc-cache -r
echo "Listo. Respaldo en $backup. Inicia con: startx"
