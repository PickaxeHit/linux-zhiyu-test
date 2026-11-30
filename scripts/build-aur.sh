#!/bin/bash
# Called as container root after installing native build dependencies.
set -euo pipefail
work=$(mktemp -d)
chmod 755 "$work"
trap 'rm -rf "$work"' EXIT
useradd -m -s /bin/bash zhiyu-aur
install -d -o zhiyu-aur -g zhiyu-aur "$work/packages"
install -d -m755 /tmp/zhiyu-aur-output
for name in qmic qrtr qbootctl hexagonrpcd; do
    commit=$(python3 -c 'import json,sys; print(json.load(open("deps/aur-lock.json"))[sys.argv[1]])' "$name")
    [[ $commit =~ ^[a-f0-9]{40}$ ]]
    src="$work/$name"
    git clone "https://aur.archlinux.org/$name.git" "$src"
    git -C "$src" checkout --detach "$commit"
    test "$(git -C "$src" rev-parse HEAD)" = "$commit"
    # The AUR hexagonrpcd PKGBUILD declares any although it builds ELF.
    # Preserve upstream sources and checksums; only fix package arch/release.
    printf '\narch=(aarch64)\npkgrel=%s\n' "${PKG_REVISION:-1}" >> "$src/PKGBUILD"
    chown -R zhiyu-aur:zhiyu-aur "$src"
    runuser -u zhiyu-aur -- env HOME=/home/zhiyu-aur PKGDEST="$work/packages" PKGEXT=.pkg.tar.zst bash -ec 'cd "$1"; makepkg --nodeps --noconfirm --cleanbuild' _ "$src"
    shopt -s nullglob
    packages=("$work/packages/$name"-*.pkg.tar.zst)
    [[ ${#packages[@]} == 1 ]]
    if [[ $name == qmic || $name == qrtr ]]; then
        pacman -U --noconfirm "${packages[0]}"
    fi
    if [[ $name != qmic ]]; then install -m644 "${packages[0]}" /tmp/zhiyu-aur-output/; fi
done
