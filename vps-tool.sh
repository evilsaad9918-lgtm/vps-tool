#!/usr/bin/env bash
set -uo pipefail
localbin="$HOME/.local/bin"
mkdir -p "$localbin" || exit 1
bin="$localbin"
if [[ -w /usr/local/bin && ${EVILSAAD_LOCAL_ONLY:-0} != 1 ]]; then bin=/usr/local/bin; fi
export PATH="$bin:$localbin:$PATH"
if [[ $bin == "$localbin" ]]; then
 for rc in "$HOME/.bashrc" "$HOME/.profile"; do
  touch "$rc"; grep -Fxq 'export PATH="$HOME/.local/bin:$PATH"' "$rc" || printf '\nexport PATH="$HOME/.local/bin:$PATH"\n' >> "$rc"
 done
fi
stage=$(mktemp -d) || exit 1
trap 'rm -rf -- "$stage"' EXIT
cat > "$stage/evilfetch" <<'PAYLOAD_evilfetch'
#!/usr/bin/env bash
# EVILFETCH — Linux system information
export LC_ALL=C
c=$'\e[1;36m'; p=$'\e[1;35m'; r=$'\e[0m'
[[ -t 1 ]] || { c=''; p=''; r=''; }
row(){ printf '%s%-12s%s %s\n' "$p" "$1:" "$r" "$2"; }
bar(){ local label=$1 used=$2 total=$3 unit=$4 pct=0 i j color; (( total > 0 )) && pct=$((used*100/total)); ((pct>100)) && pct=100; ((pct<0)) && pct=0; color=$'\e[1;32m'; ((pct>=70)) && color=$'\e[1;33m'; ((pct>=90)) && color=$'\e[1;31m'; [[ -t 1 ]] || color=''; for ((i=0;i<=pct;i+=5)); do [[ -t 1 && ${animate:-1} == 1 ]] || break; printf '\r\033[2K%s%-12s%s [' "$p" "$label:" "$r"; for ((j=0;j<20;j++)); do if ((j<i/5)); then printf '%s█%s' "$color" "$r"; else printf '░'; fi; done; printf '] %3d%%' "$i"; sleep .025; done; printf '\r\033[2K%s%-12s%s [' "$p" "$label:" "$r"; for ((j=0;j<20;j++)); do if ((j<pct/5)); then printf '%s█%s' "$color" "$r"; else printf '░'; fi; done; if [[ $unit == '%' ]]; then printf '] %d%%\n' "$pct"; else printf '] %d%%  %s / %s %s\n' "$pct" "$used" "$total" "$unit"; fi; }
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
PAYLOAD_evilfetch
cat > "$stage/evilsaad-proot" <<'PAYLOAD_evilsaad_proot'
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
    if [[ -f "$HOME/.local/bin/evilfetch" ]]; then proot-distro login ubuntu -- /bin/sh -c 'cat > /usr/local/bin/evilfetch && chmod 755 /usr/local/bin/evilfetch' < "$HOME/.local/bin/evilfetch"; fi
    for name in evilmenu eviltool evilhelp live ram cpu disk sysinfo myip location speed ports update clean services sshstatus; do
      [[ -f "$HOME/.local/bin/$name" ]] || continue
      proot-distro login ubuntu -- /bin/sh -c 'cat > "/usr/local/bin/$1" && chmod 755 "/usr/local/bin/$1"' sh "$name" < "$HOME/.local/bin/$name"
    done
    proot-distro login ubuntu -- /bin/bash -l
    return
  fi
  if ! command -v proot >/dev/null || ! command -v curl >/dev/null; then
    if [[ $(id -u) == 0 ]]; then apt-get update && apt-get install -y proot curl ca-certificates; else sudo apt-get update && sudo apt-get install -y proot curl ca-certificates; fi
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
  if [[ -f "$HOME/.local/bin/evilfetch" ]]; then install -m 755 "$HOME/.local/bin/evilfetch" "$ROOTFS/usr/local/bin/evilfetch"; fi
  for name in evilmenu eviltool evilhelp live ram cpu disk sysinfo myip location speed ports update clean services sshstatus; do
      [[ -f "$HOME/.local/bin/$name" ]] || continue
    install -m 755 "$HOME/.local/bin/$name" "$ROOTFS/usr/local/bin/$name"
  done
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

PAYLOAD_evilsaad_proot
cat > "$stage/eviltool" <<'PAYLOAD_eviltool'
#!/usr/bin/env bash
set -e
cmd=${1:-evilhelp}; shift || true
if [[ -t 1 ]]; then printf '\033[1;36m⚡ EVILSAAD • %s \033[0m\n' "$cmd"; fi
admin(){ if [[ $(id -u) == 0 ]]; then "$@"; else sudo "$@"; fi; }
need(){ command -v "$1" >/dev/null || { echo "Missing dependency: $1"; exit 1; }; }
case "$cmd" in
 evilhelp) exec evilmenu;;
 live) exec evilfetch --watch;;
 ram) free -h;;
 cpu) lscpu; evilfetch | grep 'CPU Usage' || true;;
 disk) df -h /;;
 sysinfo) exec evilfetch;;
 myip) need curl; printf 'Local: '; hostname -I || true; printf 'Public: '; curl -fsS --max-time 15 https://api.ipify.org; echo;;
 location) need curl; echo 'Approximate public IP location:'; curl -fsS --max-time 15 https://ipinfo.io/json; echo;;
 speed) need curl; echo 'Download test (10 MB):'; curl -fsSL --max-time 60 -o /dev/null -w '%{speed_download} bytes/s\n' 'https://speed.cloudflare.com/__down?bytes=10000000';;
 ports) need ss; ss -tuln;;
 update) admin apt-get update && admin apt-get upgrade;;
 clean) admin apt-get clean;;
 services) systemctl list-units --type=service --state=running --no-pager;;
 sshstatus) systemctl status ssh --no-pager || systemctl status sshd --no-pager;;
 proot-start) exec evilsaad-proot;;
 *) echo 'Unknown shortcut'; exit 1;;
esac
PAYLOAD_eviltool
names=(evilfetch live cpu ram disk myip location speed ports sysinfo update clean services sshstatus proot-start evilhelp)
for name in "${names[@]}"; do
 [[ $name == evilfetch ]] && continue
 printf '#!/usr/bin/env bash\n# EVILSAAD_SHORTCUT\nexec eviltool %s "$@"\n' "$name" > "$stage/$name"
done
put(){
 local name=$1 target
 for target in "$localbin/$name" "$bin/$name"; do
  if [[ -e $target ]] && ! cmp -s "$stage/$name" "$target" && ! grep -Eq 'EVILSAAD_SHORTCUT|EVILFETCH|EVILSAAD|ROOTFS="\$HOME/.evilsaad-ubuntu"' "$target"; then
   printf 'Conflict: preserving %s\n' "$target"; return 1
  fi
  install -m 755 "$stage/$name" "$target" || return 1
 done
}
install_one(){
 local name=$1
 case $name in
 evilfetch) ;;
 live|cpu|sysinfo) put evilfetch || return 1;;
 proot-start) put evilsaad-proot || return 1;;
 esac
 [[ $name == evilfetch ]] || put eviltool || return 1
 put "$name" || return 1
 printf '\033[1;32m[INSTALLED] %s\033[0m — run: %s\n' "$name" "$name"
 if [[ $name == evilfetch ]]; then "$bin/evilfetch" || true; fi
}
# Persist the complete installer so the menu remains available after setup.
cp "$0" "$stage/evilmenu" || exit 1
# The marker below identifies this as our own managed executable.
# EVILSAAD_SHORTCUT
put evilmenu || exit 1
put eviltool || exit 1
put evilhelp || exit 1
while true; do
 printf '\n\033[1;36m━━━━━━━━ EVILSAAD VPS TOOLKIT V4 ━━━━━━━━\033[0m\n'
 for i in "${!names[@]}"; do
  name=${names[i]}; status=$'\033[33mNot installed\033[0m'
  if [[ -x $bin/$name ]] && grep -Eq 'EVILSAAD_SHORTCUT|EVILFETCH' "$bin/$name"; then status=$'\033[32mInstalled\033[0m'; fi
  printf ' [%02d] %-15s %s\n' "$((i+1))" "$name" "$status"
 done
 printf ' [17] Install ALL\n [00] Exit\n'
 read -r -p 'Select number to install: ' choice || break
 [[ $choice =~ ^[0-9]{1,2}$ ]] || { echo 'Invalid option'; continue; }
 choice=$((10#$choice))
 case $choice in
 0) break;;
 17) for name in "${names[@]}"; do install_one "$name" || printf 'Failed: %s\n' "$name"; done;;
 1|2|3|4|5|6|7|8|9|10|11|12|13|14|15|16) install_one "${names[choice-1]}" || echo 'Installation failed';;
 *) echo 'Invalid option';;
 esac
 done
printf 'Reopen menu anytime: evilmenu or evilhelp\n'
if [[ $bin == "$localbin" ]]; then printf 'For current shell: export PATH="$HOME/.local/bin:$PATH"\n'; fi
