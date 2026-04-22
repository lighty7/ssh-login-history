#!/bin/bash
# ╔══════════════════════════════════════════════════════════════════╗
#   SSH Security Audit Dashboard v3.0
#   Modern terminal UI with full login history & threat analysis
# ╚══════════════════════════════════════════════════════════════════╝

# ─── Palette ────────────────────────────────────────────────────────
R='\033[0m'
WHITE='\033[1;97m'; GRAY='\033[0;37m'; DIM='\033[2m'; BOLD='\033[1m'
LRED='\033[1;31m'; LGREEN='\033[1;32m'; YELLOW='\033[1;33m'
CYAN='\033[0;36m'; LCYAN='\033[1;36m'; MAGENTA='\033[0;35m'
NEON='\033[38;5;118m'; ORANGE='\033[38;5;214m'
VIOLET='\033[38;5;141m'; GOLD='\033[38;5;220m'; TEAL='\033[38;5;80m'
SKY='\033[38;5;39m'; CRIMSON='\033[38;5;196m'; MINT='\033[38;5;85m'
BGDARK='\033[48;5;233m'; BGBLUE='\033[48;5;18m'; BGGREEN='\033[48;5;22m'
BGRED='\033[48;5;88m'; BGPURPLE='\033[48;5;54m'; BGCYAN='\033[48;5;30m'
BGGOLD='\033[48;5;136m'

AUTH_LOG="/var/log/auth.log"
REPORT="$HOME/ssh_audit_$(date +%Y%m%d_%H%M%S).txt"
W=74

# ─── Utilities ──────────────────────────────────────────────────────
rep() { printf "%${2}s" | tr ' ' "$1"; }

sec_open() {
  local title="$1"
  echo ""
  echo -e "${VIOLET}╭$(rep '─' $((W-2)))╮${R}"
  echo -e "${VIOLET}│${R}  ${BGPURPLE}${WHITE}  $title  ${R}"
  echo -e "${VIOLET}├$(rep '─' $((W-2)))┤${R}"
}
sec_close() { echo -e "${VIOLET}╰$(rep '─' $((W-2)))╯${R}"; }

badge_ok()   { printf "${BGGREEN}${WHITE} ✔ OK   ${R}"; }
badge_warn() { printf "${BGGOLD}${BOLD} ⚠ WARN ${R}"; }
badge_fail() { printf "${BGRED}${WHITE} ✘ FAIL ${R}"; }
badge_info() { printf "${BGCYAN}${WHITE} ● INFO ${R}"; }
badge_live() { printf "${BGBLUE}${WHITE} ◉ LIVE ${R}"; }

# ─── Spinner ────────────────────────────────────────────────────────
spin_task() {
  local msg="$1"; local cmd="$2"
  local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
  eval "$cmd" &>/dev/null &
  local pid=$! i=0
  while kill -0 $pid 2>/dev/null; do
    printf "\r  ${NEON}${frames[$((i % 10))]}${R}  ${DIM}$msg${R}   "
    sleep 0.07; ((i++))
  done
  printf "\r  ${LGREEN}✔${R}  ${MINT}$msg${R}                    \n"
}

# ─── Progress Bar ───────────────────────────────────────────────────
progress_bar() {
  local val=$1 max=$2 width=30 label="$3"
  [ "$max" -le 0 ] && max=1
  local filled=$(( val * width / max ))
  [ $filled -gt $width ] && filled=$width
  local empty=$(( width - filled ))
  local pct=$(( val * 100 / max ))
  printf "  ${CYAN}%-16s${R} ${NEON}$(rep '█' $filled)${DIM}$(rep '░' $empty)${R} ${GOLD}%3d%%${R} ${GRAY}(%s)${R}\n" \
    "$label" "$pct" "$val"
}

# ══════════════════════════════════════════════════════════════════
# BOOT SEQUENCE
# ══════════════════════════════════════════════════════════════════
clear
echo ""
echo -e "  ${NEON}${BOLD}Initializing SSH Security Dashboard...${R}"
echo ""
sleep 0.1
spin_task "Loading system information"   "sleep 0.25"
spin_task "Parsing authentication logs"  "sleep 0.25"
spin_task "Analyzing login sessions"     "sleep 0.25"
spin_task "Scanning failed attempts"     "sleep 0.25"
spin_task "Checking security config"     "sleep 0.20"
spin_task "Building threat report"       "sleep 0.20"
sleep 0.2; clear

# ══════════════════════════════════════════════════════════════════
# COLLECT DATA (all sudo calls upfront — one password prompt)
# ══════════════════════════════════════════════════════════════════
SUCCESS_LOGINS=$(sudo grep "Accepted" "$AUTH_LOG" 2>/dev/null | grep "sshd\[" | grep " ssh2$")
FAILED_LOGINS=$(sudo grep "Failed password" "$AUTH_LOG" 2>/dev/null | grep "sshd\[")
INVALID_USERS=$(sudo grep "Invalid user" "$AUTH_LOG" 2>/dev/null | grep "sshd\[")
SUDO_CMDS=$(sudo grep "sudo:.*COMMAND=" "$AUTH_LOG" 2>/dev/null)

SUCCESS_TOTAL=$(echo "$SUCCESS_LOGINS" | grep -c . 2>/dev/null || echo 0)
FAILED_TOTAL=$(echo "$FAILED_LOGINS"  | grep -c . 2>/dev/null || echo 0)
INVALID_TOTAL=$(echo "$INVALID_USERS" | grep -c . 2>/dev/null || echo 0)
SUDO_TOTAL=$(echo "$SUDO_CMDS"        | grep -c . 2>/dev/null || echo 0)
ACTIVE_SESSIONS=$(who | grep -v "^$" | wc -l)

# System info
HOSTNAME=$(hostname -f 2>/dev/null || hostname)
OS=$(lsb_release -d 2>/dev/null | cut -f2 || grep PRETTY_NAME /etc/os-release | cut -d= -f2 | tr -d '"')
KERNEL=$(uname -r); ARCH=$(uname -m)
UPTIME_STR=$(uptime -p 2>/dev/null | sed 's/up //')
LOAD=$(uptime | awk -F'load average:' '{print $2}' | xargs)
CPU_CORES=$(nproc)
MEM_USED_H=$(free -h | awk '/^Mem:/{print $3}')
MEM_TOTAL_H=$(free -h | awk '/^Mem:/{print $2}')
MEM_USED_R=$(free | awk '/^Mem:/{print $3}')
MEM_TOTAL_R=$(free | awk '/^Mem:/{print $2}')
DISK_USED_H=$(df -h / | awk 'NR==2{print $3}')
DISK_TOTAL_H=$(df -h / | awk 'NR==2{print $2}')
DISK_USED_R=$(df / | awk 'NR==2{print $3}')
DISK_TOTAL_R=$(df / | awk 'NR==2{print $2}')

{

# ══════════════════════════════════════════════════════════════════
# BANNER — Big ASCII art + bordered host info card
# ══════════════════════════════════════════════════════════════════
echo ""
echo -e "${VIOLET}$(rep '═' $W)${R}"
echo ""

# Big ASCII art title (SSH AUDIT)
echo -e "  ${NEON}${BOLD}╔$(rep '═' $((W-4)))╗${R}"
echo -e "  ${NEON}${BOLD}║$(rep ' ' $((W-4)))║${R}"
printf "  ${NEON}${BOLD}║  %-$((W-6))s║${R}\n" "███████╗███████╗██╗  ██╗     █████╗ ██╗   ██╗██████╗ ██╗████████╗"
printf "  ${NEON}${BOLD}║  %-$((W-6))s║${R}\n" "██╔════╝██╔════╝██║  ██║   ██╔══██╗██║   ██║██╔══██╗██║╚══██╔══╝"
printf "  ${NEON}${BOLD}║  %-$((W-6))s║${R}\n" "███████╗███████╗███████║   ███████║██║   ██║██║  ██║██║   ██║   "
printf "  ${NEON}${BOLD}║  %-$((W-6))s║${R}\n" "╚════██║╚════██║██╔══██║   ██╔══██║██║   ██║██║  ██║██║   ██║   "
printf "  ${NEON}${BOLD}║  %-$((W-6))s║${R}\n" "███████║███████║██║  ██║   ██║  ██║╚██████╔╝██████╔╝██║   ██║   "
printf "  ${NEON}${BOLD}║  %-$((W-6))s║${R}\n" "╚══════╝╚══════╝╚═╝  ╚═╝   ╚═╝  ╚═╝ ╚═════╝ ╚═════╝ ╚═╝   ╚═╝   "
echo -e "  ${NEON}${BOLD}║$(rep ' ' $((W-4)))║${R}"
echo -e "  ${NEON}${BOLD}╠$(rep '═' $((W-4)))╣${R}"
printf "  ${NEON}${BOLD}║${R}  ${GOLD}🖥  Host :${R}  ${WHITE}${BOLD}%-$((W-18))s${NEON}${BOLD}║${R}\n" "$HOSTNAME"
printf "  ${NEON}${BOLD}║${R}  ${GOLD}🕐  Time :${R}  ${GRAY}%-$((W-18))s${NEON}${BOLD}║${R}\n" "$(date '+%A, %d %B %Y  %H:%M:%S')"
printf "  ${NEON}${BOLD}║${R}  ${GOLD}👤  User :${R}  ${CYAN}$(whoami)${R}   ${GOLD}|${R}   ${GRAY}Kernel: ${CYAN}$KERNEL${R}$(rep ' ' 5)${NEON}${BOLD}║${R}\n"
echo -e "  ${NEON}${BOLD}║$(rep ' ' $((W-4)))║${R}"
echo -e "  ${NEON}${BOLD}╚$(rep '═' $((W-4)))╝${R}"
echo ""
echo -e "${VIOLET}$(rep '═' $W)${R}"

# ── Quick Stats Bar ──────────────────────────────────────────────
echo ""
printf "  ${BGDARK}${NEON}  ◈ %-13s${R}${BGDARK}${CRIMSON}  ◈ %-13s${R}${BGDARK}${YELLOW}  ◈ %-13s${R}${BGDARK}${SKY}  ◈ %-12s${R}${BGDARK}${ORANGE}  ◈ %-10s  ${R}\n" \
  "SUCCESS=$SUCCESS_TOTAL" "FAILED=$FAILED_TOTAL" "INVALID=$INVALID_TOTAL" "ACTIVE=$ACTIVE_SESSIONS" "SUDO=$SUDO_TOTAL"
printf "  ${BGDARK}  ${GRAY}%-15s${R}${BGDARK}  ${GRAY}%-15s${R}${BGDARK}  ${GRAY}%-15s${R}${BGDARK}  ${GRAY}%-14s${R}${BGDARK}  ${GRAY}%-12s  ${R}\n" \
  "SSH Logins OK" "Auth Failures" "Bad Usernames" "Online Now" "Root Cmds"
echo ""

# ══════════════════════════════════════════════════════════════════
# SECTION 1 — SYSTEM OVERVIEW
# ══════════════════════════════════════════════════════════════════
sec_open "📟  SYSTEM OVERVIEW"
echo ""
printf "  ${TEAL}%-18s${R} ${WHITE}%s${R}\n"      "  OS"        "$OS"
printf "  ${TEAL}%-18s${R} ${WHITE}%s${R}\n"      "  Kernel"    "$KERNEL  ($ARCH)"
printf "  ${TEAL}%-18s${R} ${WHITE}%s${R}\n"      "  Uptime"    "$UPTIME_STR"
printf "  ${TEAL}%-18s${R} ${WHITE}%s${R}\n"      "  CPU"       "$CPU_CORES cores  ·  Load: $LOAD"
printf "  ${TEAL}%-18s${R} ${WHITE}%s / %s${R}\n" "  Memory"    "$MEM_USED_H" "$MEM_TOTAL_H"
printf "  ${TEAL}%-18s${R} ${WHITE}%s / %s${R}\n" "  Disk (/)"  "$DISK_USED_H" "$DISK_TOTAL_H"
echo ""
progress_bar "$MEM_USED_R" "$MEM_TOTAL_R" "Memory"
progress_bar "$DISK_USED_R" "$DISK_TOTAL_R" "Disk (/)"
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 2 — LIVE SESSIONS
# ══════════════════════════════════════════════════════════════════
sec_open "🟢  LIVE ACTIVE SESSIONS  ·  $(badge_live)"
echo ""
printf "  ${GOLD}%-14s %-10s %-22s %-s${R}\n" "USER" "TTY" "FROM IP" "SINCE"
printf "  ${DIM}%-14s %-10s %-22s %-s${R}\n"  "──────────────" "──────────" "──────────────────────" "────────────────────"
who | while IFS= read -r line; do
  u=$(echo "$line" | awk '{print $1}')
  t=$(echo "$line" | awk '{print $2}')
  d=$(echo "$line" | awk '{print $3}')
  h=$(echo "$line" | awk '{print $4}')
  ip=$(echo "$line" | awk '{print $5}' | tr -d '()')
  [ -z "$ip" ] && ip="local"
  printf "  ${NEON}%-14s${R} ${CYAN}%-10s${R} ${ORANGE}%-22s${R} ${WHITE}%s %s${R}\n" "$u" "$t" "$ip" "$d" "$h"
done
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 3 — SUCCESSFUL LOGINS
# ══════════════════════════════════════════════════════════════════
sec_open "✅  SUCCESSFUL SSH LOGINS  ·  $(badge_ok)  ${NEON}Total: $SUCCESS_TOTAL${R}"
echo ""
if [ "$SUCCESS_TOTAL" -gt 0 ]; then
  printf "  ${GOLD}%-22s %-14s %-20s %-s${R}\n" "DATE & TIME" "USER" "SOURCE IP" "PORT"
  printf "  ${DIM}%-22s %-14s %-20s %-s${R}\n"  "──────────────────────" "──────────────" "────────────────────" "──────"
  echo "$SUCCESS_LOGINS" | tail -25 | awk '{
    split($1,dt,"T"); split(dt[2],tm,"+")
    printf "  \033[0;37m%-22s\033[0m \033[1;32m%-14s\033[0m \033[38;5;214m%-20s\033[0m \033[1;36m%s\033[0m\n",
      dt[1]" "substr(tm[1],1,8), $9, $11, $13
  }'
else
  echo -e "  ${GRAY}  No successful logins found in current log.${R}"
fi
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 4 — FAILED LOGINS
# ══════════════════════════════════════════════════════════════════
if [ "$FAILED_TOTAL" -gt 0 ]; then
  sec_open "🚨  FAILED LOGIN ATTEMPTS  ·  $(badge_fail)  ${CRIMSON}Total: $FAILED_TOTAL${R}"
  echo ""
  TOP_IP=$(echo "$FAILED_LOGINS" | grep -oP 'from \K[\d.]+' | sort | uniq -c | sort -rn | head -1 | awk '{print $2}')
  TOP_CNT=$(echo "$FAILED_LOGINS" | grep -oP 'from \K[\d.]+' | sort | uniq -c | sort -rn | head -1 | awk '{print $1}')
  echo -e "  ${LRED}◉  Top Attacker:${R}  ${ORANGE}${TOP_IP:-Unknown}${R}  ${DIM}(${TOP_CNT:-0} attempts)${R}"
  echo ""
  echo -e "  ${ORANGE}${BOLD}  Attacking IPs:${R}"
  printf "  ${GOLD}%-8s %-22s${R}\n" "  HITS" "IP ADDRESS"
  printf "  ${DIM}%-8s %-22s${R}\n"  "  ────────" "──────────────────────"
  echo "$FAILED_LOGINS" | grep -oP 'from \K[\d.]+' | sort | uniq -c | sort -rn | head -10 | \
    awk '{printf "  \033[1;31m  %-8s\033[0m \033[38;5;214m%s\033[0m\n", $1, $2}'
  echo ""
  echo -e "  ${ORANGE}${BOLD}  Targeted Usernames:${R}"
  printf "  ${GOLD}%-8s %-20s${R}\n" "  HITS" "USERNAME"
  printf "  ${DIM}%-8s %-20s${R}\n"  "  ────────" "────────────────────"
  echo "$FAILED_LOGINS" | grep -oP 'for (invalid user )?\K\w+' | sort | uniq -c | sort -rn | head -10 | \
    awk '{printf "  \033[1;31m  %-8s\033[0m \033[97m%s\033[0m\n", $1, $2}'
else
  sec_open "🚨  FAILED LOGIN ATTEMPTS  ·  $(badge_ok)"
  echo ""
  echo -e "  ${NEON}◉  ${LGREEN}Zero failed login attempts detected. Server is clean!${R}"
fi
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 5 — INVALID USERS
# ══════════════════════════════════════════════════════════════════
if [ "$INVALID_TOTAL" -gt 0 ]; then
  sec_open "👻  UNKNOWN USER ATTEMPTS  ·  $(badge_warn)  ${YELLOW}Total: $INVALID_TOTAL${R}"
  echo ""
  printf "  ${GOLD}%-8s %-20s %-s${R}\n" "  HITS" "USERNAME" "FROM IP"
  printf "  ${DIM}%-8s %-20s %-s${R}\n"  "  ────────" "────────────────────" "───────────────"
  echo "$INVALID_USERS" | awk '{print $10, $12}' | sort | uniq -c | sort -rn | head -15 | \
    awk '{printf "  \033[1;33m  %-8s\033[0m \033[1;31m%-20s\033[0m \033[38;5;214m%s\033[0m\n", $1, $2, $3}'
  echo ""
  sec_close
fi

# ══════════════════════════════════════════════════════════════════
# SECTION 6 — SESSION HISTORY
# ══════════════════════════════════════════════════════════════════
sec_open "📅  SESSION HISTORY  ·  Last 25 Sessions"
echo ""
printf "  ${GOLD}%-12s %-8s %-18s %-22s %-s${R}\n"  "USER" "TTY" "FROM IP" "LOGIN TIME" "DURATION"
printf "  ${DIM}%-12s %-8s %-18s %-22s %-s${R}\n"   "────────────" "────────" "──────────────────" "──────────────────────" "──────────"
last -25 | grep -v "^reboot" | grep -v "^wtmp" | grep -v "^$" | head -25 | \
  awk '{
    u=$1; t=$2; ip=$3
    if (ip ~ /^[0-9]/) { login=$4" "$5" "$6" "$7; dur=$8" "$9" "$10 }
    else { ip="local"; login=$3" "$4" "$5" "$6; dur=$7" "$8" "$9 }
    dc=(dur ~ /still/ ? "\033[1;32m" : "\033[0;37m")
    printf "  \033[1;32m%-12s\033[0m \033[1;36m%-8s\033[0m \033[38;5;214m%-18s\033[0m \033[37m%-22s\033[0m %s%-10s\033[0m\n", \
      u, t, ip, login, dc, dur
  }'
echo ""
echo -e "  ${DIM}${GRAY}  $(last | tail -1)${R}"
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 7 — LOGIN FREQUENCY CHART
# ══════════════════════════════════════════════════════════════════
sec_open "📊  LOGIN FREQUENCY  ·  Per User Chart"
echo ""
MAX_L=$(last | grep -v "^reboot" | grep -v "^wtmp" | grep -v "^$" | awk '{print $1}' | sort | uniq -c | sort -rn | head -1 | awk '{print $1}')
[ -z "$MAX_L" ] && MAX_L=1
printf "  ${GOLD}%-16s  %-34s %-4s  ${R}\n" "USER" "SESSIONS" "COUNT"
printf "  ${DIM}%-16s  %-34s %-4s  ${R}\n"  "────────────────" "──────────────────────────────────" "─────"
last | grep -v "^reboot" | grep -v "^wtmp" | grep -v "^$" | \
  awk '{print $1}' | sort | uniq -c | sort -rn | \
  while read cnt usr; do
    filled=$(( cnt * 32 / MAX_L ))
    empty=$(( 32 - filled ))
    printf "  ${LGREEN}%-16s${R}  ${NEON}$(rep '█' $filled)${DIM}$(rep '░' $empty)${R}  ${GOLD}%-4s${R} ${GRAY}logins${R}\n" \
      "$usr" "$cnt"
  done
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 8 — SUDO HISTORY
# ══════════════════════════════════════════════════════════════════
sec_open "🛡️   SUDO COMMAND HISTORY  ·  $(badge_info)  Last 15 Commands"
echo ""
echo -e "  ${CYAN}Total sudo commands recorded: ${GOLD}${BOLD}$SUDO_TOTAL${R}"
echo ""
printf "  ${GOLD}%-22s %-12s %-s${R}\n" "DATE & TIME" "USER" "COMMAND"
printf "  ${DIM}%-22s %-12s %-s${R}\n"  "──────────────────────" "────────────" "──────────────────────────────────────────"
echo "$SUDO_CMDS" | tail -15 | awk '{
  split($1,dt,"T"); split(dt[2],tm,"+")
  user=""
  for(i=1;i<=NF;i++) if($i~/^USER=/) user=substr($i,6)
  cmd=""
  for(i=1;i<=NF;i++) if($i~/^COMMAND=/) { cmd=substr($0,index($0,$i)); break }
  printf "  \033[0;37m%-22s\033[0m \033[1;32m%-12s\033[0m \033[1;36m%s\033[0m\n", \
    dt[1]" "substr(tm[1],1,8), user, substr(cmd,1,48)
}'
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 9 — SECURITY CONFIG
# ══════════════════════════════════════════════════════════════════
sec_open "🔒  SSH SECURITY CONFIGURATION CHECK"
echo ""
SSHD="/etc/ssh/sshd_config"

chk() {
  local label=$1 key=$2 good=$3 rec=$4
  local val=$(sudo grep -iE "^[[:space:]]*${key}[[:space:]]" "$SSHD" 2>/dev/null | awk '{print $2}' | head -1)
  [ -z "$val" ] && val="(default)"
  if echo "$val" | grep -iEq "$good"; then
    printf "  ${NEON}✔${R}  ${WHITE}%-30s${R}  ${LGREEN}%-14s${R}\n" "$label" "$val"
  else
    printf "  ${CRIMSON}✘${R}  ${WHITE}%-30s${R}  ${LRED}%-14s${R}  ${YELLOW}← %s${R}\n" "$label" "$val" "$rec"
  fi
}

chk "PasswordAuthentication"   "PasswordAuthentication"   "^no$"           "Use keys instead"
chk "PermitRootLogin"          "PermitRootLogin"           "no|prohibit"    "Disable root login"
chk "PubkeyAuthentication"     "PubkeyAuthentication"      "^yes$"          "Enable key auth"
chk "X11Forwarding"            "X11Forwarding"             "^no$"           "Disable X11"
chk "MaxAuthTries"             "MaxAuthTries"              "^[1-3]$"        "Set to 3 or less"
chk "ClientAliveInterval"      "ClientAliveInterval"       "^[1-9][0-9]*$"  "Set idle timeout"
chk "AllowTcpForwarding"       "AllowTcpForwarding"        "^no$"           "Disable port forwarding"
chk "LoginGraceTime"           "LoginGraceTime"            "^[0-9][0-9]s?$" "Set to 30s"
chk "Protocol"                 "Protocol"                  "^2$|default"    "Protocol 2 only"

echo ""
printf "  "
if systemctl is-active --quiet fail2ban 2>/dev/null; then
  printf "${NEON}✔${R}  ${WHITE}%-30s${R}  ${LGREEN}%-14s${R}\n" "Fail2ban (brute-force)" "ACTIVE"
else
  printf "${CRIMSON}✘${R}  ${WHITE}%-30s${R}  ${LRED}%-14s${R}  ${YELLOW}← apt install fail2ban${R}\n" "Fail2ban (brute-force)" "INACTIVE"
fi

printf "  "
if ufw status 2>/dev/null | grep -q "Status: active"; then
  printf "${NEON}✔${R}  ${WHITE}%-30s${R}  ${LGREEN}%-14s${R}\n" "UFW Firewall" "ACTIVE"
else
  printf "${CRIMSON}✘${R}  ${WHITE}%-30s${R}  ${LRED}%-14s${R}  ${YELLOW}← sudo ufw enable${R}\n" "UFW Firewall" "INACTIVE"
fi

printf "  "
if systemctl is-active --quiet sshd 2>/dev/null || systemctl is-active --quiet ssh 2>/dev/null; then
  printf "${NEON}✔${R}  ${WHITE}%-30s${R}  ${LGREEN}%-14s${R}\n" "SSH Service" "RUNNING"
else
  printf "${CRIMSON}✘${R}  ${WHITE}%-30s${R}  ${LRED}%-14s${R}\n" "SSH Service" "STOPPED?"
fi
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# SECTION 10 — LOG ARCHIVES
# ══════════════════════════════════════════════════════════════════
sec_open "📦  LOG ARCHIVES  ·  Available History Files"
echo ""
printf "  ${GOLD}%-44s %-8s  %-s${R}\n" "FILE" "SIZE" "LAST MODIFIED"
printf "  ${DIM}%-44s %-8s  %-s${R}\n"  "────────────────────────────────────────────" "────────" "─────────────────"
ls -lh /var/log/auth.log* 2>/dev/null | \
  awk '{printf "  \033[1;36m%-44s\033[0m \033[38;5;220m%-8s\033[0m  \033[37m%s %s %s\033[0m\n", $NF, $5, $6, $7, $8}'
echo ""
WTMP_OLDEST=$(last | tail -1)
echo -e "  ${GRAY}  Session history: ${CYAN}$WTMP_OLDEST${R}"
echo ""
sec_close

# ══════════════════════════════════════════════════════════════════
# FOOTER
# ══════════════════════════════════════════════════════════════════
echo ""
echo -e "${VIOLET}$(rep '═' $W)${R}"
echo ""
echo -e "  ${LGREEN}${BOLD}  ✔  Report complete!${R}"
echo -e "  ${GRAY}  Saved → ${CYAN}$REPORT${R}"
echo -e "  ${DIM}${GRAY}  Run ${CYAN}cat $REPORT${GRAY} for plain-text version${R}"
echo ""
echo -e "  ${DIM}${VIOLET}SSH AUDIT DASHBOARD  ·  $(date '+%H:%M:%S')  ·  $(hostname)${R}"
echo ""
echo -e "${VIOLET}$(rep '═' $W)${R}"
echo ""

} 2>&1 | tee "$REPORT"
