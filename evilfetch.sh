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
