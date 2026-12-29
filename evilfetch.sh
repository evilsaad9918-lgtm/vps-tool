#!/usr/bin/env bash
set -euo pipefail
mkdir -p "$HOME/.local/bin"
cat > "$HOME/.local/bin/evilfetch" <<'EVILFETCH_SCRIPT'
#!/usr/bin/env bash
# EVILFETCH — Linux system information
export LC_ALL=C
c=$'\e[1;36m'; p=$'\e[1;35m'; r=$'\e[0m'
[[ -t 1 ]] || { c=''; p=''; r=''; }
row(){ printf '%s%-12s%s %s\n' "$p" "$1:" "$r" "$2"; }
bar(){ local label=$1 used=$2 total=$3 unit=$4 pct=0 i j color; (( total > 0 )) && pct=$((used*100/total)); ((pct>100)) && pct=100; ((pct<0)) && pct=0; color=$'\e[1;32m'; ((pct>=70)) && color=$'\e[1;33m'; ((pct>=90)) && color=$'\e[1;31m'; [[ -t 1 ]] || color=''; for ((i=0;i<=pct;i+=5)); do [[ -t 1 && ${animate:-1} == 1 ]] || break; printf '\r%s%-12s%s [' "$p" "$label:" "$r"; for ((j=0;j<20;j++)); do if ((j<i/5)); then printf '%s█%s' "$color" "$r"; else printf '░'; fi; done; printf '] %3d%%' "$i"; sleep .025; done; printf '\r%s%-12s%s [' "$p" "$label:" "$r"; for ((j=0;j<20;j++)); do if ((j<pct/5)); then printf '%s█%s' "$color" "$r"; else printf '░'; fi; done; if [[ $unit == '%' ]]; then printf '] %d%%\n' "$pct"; else printf '] %d%%  %s / %s %s\n' "$pct" "$used" "$total" "$unit"; fi; }
cpu_sample(){
 awk '/^cpu /{total=0; for(i=2;i<=9;i++) total+=$i; print total,$5+$6; exit}' /proc/stat
}
show(){
 local t1 i1 t2 i2 cpu_pct
 read -r t1 i1 < <(cpu_sample)
 sleep 0.5
 read -r t2 i2 < <(cpu_sample)

 printf '%s⚡ E V I L F E T C H ⚡%s\n' "$c" "$r"
 printf '%s%s@%s%s\n' "$p" "$(id -un)" "$(hostname)" "$r"
 printf '%s\n' '────────────────────────────────────────'
 row OS "$(. /etc/os-release 2>/dev/null; echo "${PRETTY_NAME:-Linux}") $(uname -m)"
 row Host "$(cat /sys/class/dmi/id/product_name 2>/dev/null || echo Unknown)"
 row Kernel "$(uname -r)"
 row Uptime "$(uptime -p 2>/dev/null || uptime)"
 row Shell "${SHELL:-bash}"
 row CPU "$(awk -F ': *' '/model name|Hardware/{print $2;exit}' /proc/cpuinfo) ($(nproc 2>/dev/null || echo '?') cores)"
 read -r mt mu < <(awk '/^MemTotal:/{t=$2}/^MemAvailable:/{a=$2}END{printf "%d %d\n",t/1024,(t-a)/1024}' /proc/meminfo)
 read -r dt du < <(df -Pm / | awk 'NR==2{print $2,$3}')
 if [[ $t1 =~ ^[0-9]+$ && $t2 =~ ^[0-9]+$ && $i1 =~ ^[0-9]+$ && $i2 =~ ^[0-9]+$ ]] && ((t2>t1)); then
 cpu_pct=$((100*((t2-t1)-(i2-i1))/(t2-t1)))
 ((cpu_pct<0)) && cpu_pct=0
 ((cpu_pct>100)) && cpu_pct=100
 bar 'CPU Usage' "$cpu_pct" 100 '%'
 else
 row 'CPU Usage' 'Unavailable'
 fi
 bar Memory "${mu:-0}" "${mt:-0}" MiB
 bar Disk "${du:-0}" "${dt:-0}" MiB
 printf '\n'; if [[ -t 1 ]]; then for n in {40..47}; do printf '\e[%sm   \e[0m' "$n"; done; printf '\n'; for n in {100..107}; do printf '\e[%sm   \e[0m' "$n"; done; printf '\n'; fi
}
case ${1:-} in
 --watch) animate=0; trap 'printf "\e[?25h"; exit' INT TERM; printf '\e[?25l'; while true; do printf '\e[H\e[2J'; show; sleep 2; done;;
 --install) mkdir -p "$HOME/.local/bin"; install -m 755 "$0" "$HOME/.local/bin/evilfetch"; echo 'Installed. Run ~/.local/bin/evilfetch';;
 *) show;;
esac
EVILFETCH_SCRIPT
chmod +x "$HOME/.local/bin/evilfetch"
if [[ -w /usr/local/bin ]]; then
  install -m 755 "$HOME/.local/bin/evilfetch" /usr/local/bin/evilfetch
else
  path_line='export PATH="$HOME/.local/bin:$PATH"'
  touch "$HOME/.bashrc"
  grep -Fxq "$path_line" "$HOME/.bashrc" || printf '\n%s\n' "$path_line" >> "$HOME/.bashrc"
fi
export PATH="$HOME/.local/bin:$PATH"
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
    proot-distro login ubuntu -- mkdir -p /usr/local/bin
    proot-distro login ubuntu -- /bin/sh -c 'cat > /usr/local/bin/evilfetch && chmod 755 /usr/local/bin/evilfetch' < "$HOME/.local/bin/evilfetch"
    proot-distro login ubuntu -- /bin/bash -l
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
  mkdir -p "$ROOTFS/root" "$ROOTFS/usr/local/bin"
  install -m 755 "$HOME/.local/bin/evilfetch" "$ROOTFS/usr/local/bin/evilfetch"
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
"$HOME/.local/bin/evilfetch" || true
exec bash "$HOME/.local/bin/evilsaad-proot"
