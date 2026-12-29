#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/evilsaad-proot" <<'EVILSAAD_SCRIPT'
#!/usr/bin/env bash
set -euo pipefail
ROOTFS="$HOME/.evilsaad-ubuntu"
start_proot() {
  printf '\n[1/5] Checking dependencies...\n'
  if command -v pkg >/dev/null 2>&1; then
    pkg install -y proot-distro
    printf '[2/5] Checking Ubuntu RootFS...\n'
    if ! proot-distro login ubuntu -- /bin/true >/dev/null 2>&1; then proot-distro install ubuntu; fi
    printf '[3/5] Checking PRoot binary...\n'
    command -v proot
    printf '[4/5] Preparing environment...\n[5/5] Starting Ubuntu...\n'
    proot-distro login ubuntu
    return
  fi
  if ! command -v proot >/dev/null || ! command -v curl >/dev/null; then
    sudo apt-get update && sudo apt-get install -y proot curl ca-certificates
  fi
  printf '[2/5] Checking Ubuntu RootFS...\n'
  if [[ ! -x "$ROOTFS/bin/bash" ]]; then
    case "$(uname -m)" in x86_64) arch=amd64;; aarch64) arch=arm64;; *) echo 'Unsupported architecture'; return 1;; esac
    mkdir -p "$ROOTFS"
    curl -fL --retry 3 "https://cdimage.ubuntu.com/ubuntu-base/releases/24.04/release/ubuntu-base-24.04.4-base-${arch}.tar.gz" | tar --no-same-owner -xz -C "$ROOTFS"
  fi
  printf '[3/5] Checking PRoot binary...\n'
  command -v proot
  printf '[4/5] Preparing environment...\n'
  mkdir -p "$ROOTFS/root"
  cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf"
  printf '[5/5] System information: %s\n' "$(uname -m)"
  proot -0 -r "$ROOTFS" -b /dev -b /proc -b /sys -w /root /usr/bin/env -i HOME=/root TERM="${TERM:-xterm}" PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin /bin/bash --login
}
printf '\n'
printf '  \033[1;38;5;51m█████ \033[1;38;5;45m██  ██ \033[1;38;5;39m████ \033[1;38;5;99m██    \033[1;38;5;135m█████ \033[1;38;5;171m ███  \033[1;38;5;207m ███  \033[1;38;5;213m████ \033[0m\n'
printf '  \033[1;38;5;51m██    \033[1;38;5;45m██  ██ \033[1;38;5;39m ██  \033[1;38;5;99m██    \033[1;38;5;135m██    \033[1;38;5;171m██ ██ \033[1;38;5;207m██ ██ \033[1;38;5;213m██ ██\033[0m\n'
printf '  \033[1;38;5;51m████  \033[1;38;5;45m██  ██ \033[1;38;5;39m ██  \033[1;38;5;99m██    \033[1;38;5;135m█████ \033[1;38;5;171m█████ \033[1;38;5;207m█████ \033[1;38;5;213m██ ██\033[0m\n'
printf '  \033[1;38;5;51m██    \033[1;38;5;45m ██ ██ \033[1;38;5;39m ██  \033[1;38;5;99m██    \033[1;38;5;135m   ██ \033[1;38;5;171m██ ██ \033[1;38;5;207m██ ██ \033[1;38;5;213m██ ██\033[0m\n'
printf '  \033[1;38;5;51m█████ \033[1;38;5;45m  ██   \033[1;38;5;39m████ \033[1;38;5;99m█████ \033[1;38;5;135m█████ \033[1;38;5;171m██ ██ \033[1;38;5;207m██ ██ \033[1;38;5;213m████ \033[0m\n'
printf '\033[1;36m  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m\n'
printf '\033[1;97m             U B U N T U  •  P R O O T\033[0m\n'
printf '\033[1;36m  ━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━\033[0m\n\n'
printf '\033[1;92m  [ 1 ]  PROOT START\033[0m\n\033[1;91m  [ 2 ]  EXIT\033[0m\n\n'
read -r -p 'Select option: ' choice
case "$choice" in 1) start_proot;; 2) exit 0;; *) echo 'Invalid option'; exit 1;; esac

EVILSAAD_SCRIPT
chmod +x "$HOME/.local/bin/evilsaad-proot"
printf 'Installed EVILSAAD PRoot Manager.\n'
exec bash "$HOME/.local/bin/evilsaad-proot"
