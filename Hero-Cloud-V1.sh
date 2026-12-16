#!/usr/bin/env bash
# Hero Cloud V1 Full Installer - Pterodactyl Panel, Wings and Cloudflare DNS helper
# Hero Cloud V1 build
# Wraps the community pterodactyl-installer; not affiliated with Pterodactyl.
set -Eeuo pipefail

[[ ${EUID:-$(id -u)} -eq 0 ]] || { echo 'Please run as root: sudo bash Hero-Cloud-V1-God.sh'; exit 1; }

RED='\033[0;31m'; GREEN='\033[0;32m'; CYAN='\033[0;36m'; NC='\033[0m'
info(){ echo -e "${CYAN}$*${NC}"; }
ok(){ echo -e "${GREEN}$*${NC}"; }
die(){ echo -e "${RED}ERROR: $*${NC}" >&2; exit 1; }

. /etc/os-release
case "${ID:-}" in
  ubuntu) [[ "${VERSION_ID:-}" == '22.04' || "${VERSION_ID:-}" == '24.04' ]] || die 'Supported OS: Ubuntu 22.04/24.04, Debian 12/13.' ;;
  debian) [[ "${VERSION_ID:-}" == '12' || "${VERSION_ID:-}" == '13' ]] || die 'Supported OS: Ubuntu 22.04/24.04, Debian 12/13.' ;;
  *) die 'Supported OS: Ubuntu 22.04/24.04, Debian 12/13.' ;;
esac
[[ "$(dpkg --print-architecture)" == amd64 ]] || die 'This installer currently supports amd64 only.'

# Dashboard colors and live host metrics (matches the supplied Obsidian layout).
PURPLE='\033[0;35m'; YELLOW='\033[1;33m'; DIM='\033[0;90m'; WHITE='\033[1;37m'; BLUE='\033[0;34m'; BGRED='\033[41;97m'; LILAC='\033[38;5;183m'; HOTPURPLE='\033[38;5;201m'


big_panel_header(){
  local title="$1" subtitle="${2:-}"
  printf '\n%b╔══════════════════════════════════════════════════════════════════════╗%b\n' "$HOTPURPLE" "$NC"
  printf '%b║%b                 %bH E R O   C L O U D   V1%b                 %b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$NC" "$HOTPURPLE" "$NC"
  printf '%b╠══════════════════════════════════════════════════════════════════════╣%b\n' "$HOTPURPLE" "$NC"
  printf '%b║%b  %b%-68.68s%b%b║%b\n' "$HOTPURPLE" "$NC" "$LILAC" "$title" "$NC" "$HOTPURPLE" "$NC"
  [[ -z "$subtitle" ]] || printf '%b║%b  %b%-68.68s%b%b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$subtitle" "$NC" "$HOTPURPLE" "$NC"
  printf '%b╚══════════════════════════════════════════════════════════════════════╝%b\n\n' "$HOTPURPLE" "$NC"
}

human_uptime(){
  local sec days hours mins
  sec="$(cut -d. -f1 /proc/uptime 2>/dev/null || echo 0)"
  days=$((sec/86400)); hours=$(((sec%86400)/3600)); mins=$(((sec%3600)/60))
  if (( days > 0 )); then printf '%s days, %s hours' "$days" "$hours"; else printf '%s hours, %s minutes' "$hours" "$mins"; fi
}
cpu_usage(){
  local a b c d idle total diff
  read -r _ a b c d _ < /proc/stat
  total=$((a+b+c+d)); idle=$d
  sleep 0.15
  read -r _ a b c d _ < /proc/stat
  local total2=$((a+b+c+d)) idle2=$d
  diff=$((total2-total)); (( diff > 0 )) && printf '%s' "$(((diff-(idle2-idle))*100/diff))" || printf '0'
}
ram_usage(){ awk '/MemTotal/ {t=$2} /MemAvailable/ {a=$2} END {if(t>0) printf "%d", (t-a)*100/t; else print 0}' /proc/meminfo; }
network_state(){ if curl -4fsS --max-time 3 https://api.ipify.org >/dev/null 2>&1; then printf 'CONNECTED'; else printf 'OFFLINE'; fi; }

dashboard(){
  local host up cpu ram disk net
  host="$(hostname -s 2>/dev/null || hostname)"; up="$(human_uptime)"; cpu="$(cpu_usage)"; ram="$(ram_usage)"; disk="$(df -P / | awk 'NR==2 {gsub(/%/,"",$5); print $5}')"; net="$(network_state)"
  clear 2>/dev/null || true
  printf '\n  %b▰ VPS: %-16s%b  %b◷ %-22s%b  %b▣ DISK: %s%%%b  %b▣ RAM: %s%%%b\n\n' "$BLUE" "$host" "$NC" "$PURPLE" "$up" "$NC" "$GREEN" "$disk" "$NC" "$CYAN" "$ram" "$NC"

  # Bold compact Hero Cloud wordmark: consistent width for mobile terminals.
  printf '  %b╔════════════════════════════════════════════════════════════════════╗%b\n' "$HOTPURPLE" "$NC"
  printf '  %b║%b              %b██╗  ██╗███████╗██████╗  ██████╗%b                   %b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$NC" "$HOTPURPLE" "$NC"
  printf '  %b║%b              %b██║  ██║██╔════╝██╔══██╗██╔═══██╗%b                  %b║%b\n' "$HOTPURPLE" "$NC" "$BLUE" "$NC" "$HOTPURPLE" "$NC"
  printf '  %b║%b              %b███████║█████╗  ██████╔╝██║   ██║%b                  %b║%b\n' "$HOTPURPLE" "$NC" "$PURPLE" "$NC" "$HOTPURPLE" "$NC"
  printf '  %b║%b              %b██╔══██║██╔══╝  ██╔══██╗██║   ██║%b                  %b║%b\n' "$HOTPURPLE" "$NC" "$YELLOW" "$NC" "$HOTPURPLE" "$NC"
  printf '  %b║%b              %b██║  ██║███████╗██║  ██║╚██████╔╝%b                  %b║%b\n' "$HOTPURPLE" "$NC" "$GREEN" "$NC" "$HOTPURPLE" "$NC"
  printf '  %b╚════════════════════════════════════════════════════════════════════╝%b\n' "$HOTPURPLE" "$NC"
  printf '                    %b✦ H E R O   C L O U D   V 1 ✦%b\n' "$LILAC" "$NC"
  printf '  %b━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%b\n' "$LILAC" "$NC"

  printf '\n%b● SYSTEM STATUS%b\n' "$LILAC" "$NC"
  printf '  %bCPU Usage: %-4s%%     RAM Usage: %-4s%%     DISK: %-4s%%     Network: %b%b%b\n' "$LILAC" "$cpu" "$ram" "$disk" "$GREEN" "$net" "$NC"
  printf '\n%b▸ DEPLOYMENT & SERVICES%b\n' "$HOTPURPLE" "$NC"
  printf '  %b[1] VPS DEPLOY%b                    %b[5] THEMES (PANEL 2.0+)%b\n' "$LILAC" "$NC" "$LILAC" "$NC"
  printf '  %b[2] PANEL & VPS CENTER%b           %b[6] SYSTEM (COMING SOON)%b\n' "$LILAC" "$NC" "$LILAC" "$NC"
  printf '  %b[3] WINGS & NODE%b                 %b[7] CONTAINER (COMING SOON)%b\n' "$LILAC" "$NC" "$LILAC" "$NC"
  printf '  %b[8] NEW MODULE%b                   %b(COMING SOON)%b\n' "$LILAC" "$NC" "$DIM" "$NC"
  printf '\n%b⚙ MAINTENANCE & TOOLS%b\n' "$HOTPURPLE" "$NC"
  printf '  %b[4] TOOLBOX / TOKEN%b              %b[0] SHUTDOWN%b\n' "$LILAC" "$NC" "$BGRED" "$NC"
  printf '  %b[9] EXTRAS%b                      %b(COMING SOON)%b\n' "$LILAC" "$NC" "$DIM" "$NC"
  printf '\n%b━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%b\n' "$LILAC" "$NC"
}

panel_menu(){
  while true; do
    clear 2>/dev/null || true
    printf '\n%b╔══════════════════════════════════════════════════════════════╗%b\n' "$HOTPURPLE" "$NC"
    printf '%b║%b                    %bH E R O   C L O U D%b                    %b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                     %bV1 GOD • PANEL CENTER%b                      %b║%b\n' "$HOTPURPLE" "$NC" "$LILAC" "$NC" "$HOTPURPLE" "$NC"
    printf '%b╚══════════════════════════════════════════════════════════════╝%b\n\n' "$HOTPURPLE" "$NC"
    printf '  %b[01]%b  %bMINECRAFT PANEL INSTALL CENTER%b  %b➜%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$LILAC" "$NC"
    printf '  %b[02]%b  %bVPS PANEL INSTALL CENTER%b        %b➜%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$LILAC" "$NC"
    printf '  %b[00]%b  %bBack to Home%b\n\n' "$WHITE" "$NC" "$DIM" "$NC"
    printf '%b━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%b\n' "$LILAC" "$NC"
    read -r -p '  Select Panel Number: ' sub
    case "$sub" in
      1|01) minecraft_panel_menu ;;
      2|02) vps_panel_menu ;;
      0|00) return 0 ;;
      *) echo 'Invalid option.'; sleep 1 ;;
    esac
  done
}

minecraft_panel_menu(){
  local m
  while true; do
    clear 2>/dev/null || true
    printf '\n%b╔══════════════════════════════════════════════════════════════════════════╗%b\n' "$HOTPURPLE" "$NC"
    printf '%b║%b              %bH E R O   C L O U D  •  M I N E C R A F T%b               %b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                    %bPANEL INSTALL CENTER%b                              %b║%b\n' "$HOTPURPLE" "$NC" "$LILAC" "$NC" "$HOTPURPLE" "$NC"
    printf '%b╚══════════════════════════════════════════════════════════════════════════╝%b\n\n' "$HOTPURPLE" "$NC"
    printf '%b  ┌─ OPEN-SOURCE / SELF-HOSTED ────────────────────────────────────────────┐%b\n' "$LILAC" "$NC"
    printf '  %b[01]%b %-25b %b[06]%b %bMCSManager%b\n' "$CYAN" "$NC" 'Pterodactyl Panel' "$CYAN" "$NC" "$GREEN" "$NC"
    printf '  %b[02]%b %-25b %b[07]%b %bAMP (CubeCoders) — LICENSED%b\n' "$CYAN" "$NC" 'Pelican Panel' "$CYAN" "$NC" "$YELLOW" "$NC"
    printf '  %b[03]%b %-25b %b[08]%b %bMulticraft — LICENSED%b\n' "$CYAN" "$NC" 'PufferPanel' "$CYAN" "$NC" "$YELLOW" "$NC"
    printf '  %b[04]%b %-25b %b[09]%b %bMineOS — LEGACY%b\n' "$CYAN" "$NC" 'Crafty Controller' "$CYAN" "$NC" "$DIM" "$NC"
    printf '  %b[05]%b %-25b %b[10]%b %bMcMyAdmin — LEGACY%b\n' "$CYAN" "$NC" 'FeatherPanel' "$CYAN" "$NC" "$DIM" "$NC"
    printf '%b  └──────────────────────────────────────────────────────────────────────┘%b\n\n' "$LILAC" "$NC"
    printf '  %b[00]%b  %bBack to Panel Center%b\n\n' "$WHITE" "$NC" "$DIM" "$NC"
    printf '%b━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%b\n' "$LILAC" "$NC"
    read -r -p '  Select Minecraft Panel Number: ' m
    case "$m" in
      1|01) pterodactyl_manager ;;
      2|02) pelican_manager ;;
      3|03) pufferpanel_manager ;;
      4|04) crafty_manager ;;
      5|05) featherpanel_manager ;;
      6|06) mcsm_manager ;;
      7|07) licensed_panel_notice 'AMP (CubeCoders)' 'https://cubecoders.com/AMP' ;;
      8|08) licensed_panel_notice 'Multicraft' 'https://www.multicraft.org/site/docs/install' ;;
      9|09) legacy_panel_notice 'MineOS' 'This is a legacy project; no maintained, verified installer is bundled.' 'https://github.com/hexparrot/mineos-node' ;;
      10) legacy_panel_notice 'McMyAdmin' 'This is a legacy/discontinued option; no maintained, verified installer is bundled.' 'https://www.mcmyadmin.com/' ;;
      0|00) return 0 ;;
      *) echo 'Invalid option.'; sleep 1 ;;
    esac
  done
}

licensed_panel_notice(){
  local title="$1" url="$2"
  coming_soon "$title — LICENSED INSTALL FLOW (OFFICIAL LICENSE REQUIRED)"
  printf 'Official information: %s\n' "$url"
  read -r -p 'Press Enter to return...' _
}
legacy_panel_notice(){
  local title="$1" message="$2" url="$3"
  coming_soon "$title — LEGACY INSTALLER"
  printf '%s\n' "$message" "Project information: $url"
  read -r -p 'Press Enter to return...' _
}

manager_action(){
  local title="$1" install_fn="$2" update_fn="$3" uninstall_fn="$4" status_fn="$5" action
  while true; do
    clear 2>/dev/null || true
    printf '\n%b╔══════════════════════════════════════════════════════════════════════╗%b\n' "$HOTPURPLE" "$NC"
    printf '%b║%b  %b%-68.68s%b%b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$title" "$NC" "$HOTPURPLE" "$NC"
    printf '%b╠══════════════════════════════════════════════════════════════════════╣%b\n' "$HOTPURPLE" "$NC"
    printf '%b║%b                                                                      %b║%b\n' "$HOTPURPLE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b       %b[1]  INSTALL%b                                                 %b║%b\n' "$HOTPURPLE" "$NC" "$GREEN" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                                                                      %b║%b\n' "$HOTPURPLE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b       %b[2]  UPDATE%b                                                  %b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                                                                      %b║%b\n' "$HOTPURPLE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b       %b[3]  UNINSTALL%b                                               %b║%b\n' "$HOTPURPLE" "$NC" "$RED" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                                                                      %b║%b\n' "$HOTPURPLE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b       %b[4]  STATUS / CHECK%b                                          %b║%b\n' "$HOTPURPLE" "$NC" "$YELLOW" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                                                                      %b║%b\n' "$HOTPURPLE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b       %b[0]  BACK%b                                                    %b║%b\n' "$HOTPURPLE" "$NC" "$WHITE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                                                                      %b║%b\n' "$HOTPURPLE" "$NC" "$HOTPURPLE" "$NC"
    printf '%b╚══════════════════════════════════════════════════════════════════════╝%b\n\n' "$HOTPURPLE" "$NC"
    read -r -p '  CHOOSE ACTION: ' action
    case "$action" in
      1) if "$install_fn"; then :; else echo 'Install action failed; returning to manager.'; fi ;;
      2) if "$update_fn"; then :; else echo 'Update action failed; returning to manager.'; fi ;;
      3) if "$uninstall_fn"; then :; else echo 'Uninstall action failed; returning to manager.'; fi ;;
      4) if "$status_fn"; then :; else echo 'Status check reported an issue.'; fi ;;
      0) return 0 ;;
      *) echo 'Invalid option.'; sleep 1 ;;
    esac
    read -r -p 'Press Enter to return...' _
  done
}

pterodactyl_manager(){
  manager_action 'PTERODACTYL' pterodactyl_install pterodactyl_update pterodactyl_uninstall pterodactyl_status
}
pterodactyl_install(){ install_upstream 0; }
pterodactyl_update(){
  local panel='/var/www/pterodactyl'
  [[ -f "$panel/artisan" && -d "$panel/.git" ]] || { echo 'Pterodactyl source install or artisan file not found; refusing an unsafe update.'; return 1; }
  command -v composer >/dev/null 2>&1 || { echo 'Composer is required for the panel update.'; return 1; }
  command -v php >/dev/null 2>&1 || { echo 'PHP is required for the panel update.'; return 1; }
  echo 'This updates Pterodactyl panel code and runs database migrations. Back up the database first.'
  read -r -p 'Continue with panel update? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  cd "$panel" || return 1
  php artisan down || true
  local rc=0
  git fetch --all --tags && git pull --ff-only && \
    composer install --no-dev --optimize-autoloader --no-interaction && \
    php artisan migrate --seed --force && \
    php artisan view:clear && php artisan config:clear && php artisan cache:clear && \
    { [[ ! -f package.json ]] || { command -v yarn >/dev/null 2>&1 && yarn install --production=false --frozen-lockfile && yarn build:production; }; } || rc=$?
  if (( rc == 0 )); then
    php artisan up || rc=$?
  else
    php artisan up || true
  fi
  if (( rc == 0 )); then
    systemctl restart pteroq 2>/dev/null || true
    ok 'Pterodactyl panel update completed.'
  else
    echo "Pterodactyl update failed (exit $rc). Maintenance mode was asked to exit; inspect the output before retrying."
  fi
  return "$rc"
}
pterodactyl_uninstall(){
  local panel='/var/www/pterodactyl'
  [[ -d "$panel" ]] || { echo 'Pterodactyl panel files not found.'; return 1; }
  echo 'WARNING: this permanently deletes /var/www/pterodactyl and the Pterodactyl queue service.'
  echo 'The database, database user, Wings, server files and shared Nginx/PHP packages are NOT deleted.'
  read -r -p 'Delete the Pterodactyl panel files now? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled. Nothing was removed.'; return 0; }
  systemctl disable --now pteroq 2>/dev/null || true
  rm -f /etc/systemd/system/pteroq.service
  systemctl daemon-reload
  rm -rf -- "$panel"
  ok 'Pterodactyl panel files and pteroq service removed. Database and Wings were preserved.'
}

pterodactyl_status(){
  if [[ -f /var/www/pterodactyl/artisan ]]; then
    echo 'Panel files: FOUND'
    systemctl --no-pager --full status nginx php*-fpm pteroq 2>/dev/null | sed -n '1,35p' || true
  else echo 'Pterodactyl Panel: NOT FOUND'; fi
}

pelican_manager(){ manager_action 'PELICAN PANEL' pelican_install pelican_update pelican_uninstall pelican_status; }
pelican_install(){
  command -v docker >/dev/null 2>&1 || echo 'Pelican official installer can install Docker if required.'
  if [[ -d /opt/pelican ]]; then echo 'Pelican directory already exists. Choose Update instead.'; return 1; fi
  echo 'Official Pelican installer will be downloaded and reviewed before execution.'
  local tmp
  tmp="$(mktemp)"
  if ! curl -fsSL https://pelican.dev/install.sh -o "$tmp"; then rm -f "$tmp"; echo 'Download failed.'; return 1; fi
  bash "$tmp" --interactive
  local rc=$?
  rm -f "$tmp"
  return "$rc"
}
pelican_update(){
  if [[ ! -x /opt/pelican/deploy.sh ]]; then echo 'Pelican deploy script not found at /opt/pelican/deploy.sh.'; return 1; fi
  /opt/pelican/deploy.sh
}
pelican_uninstall(){
  [[ -d /opt/pelican ]] || { echo 'Pelican installation not found.'; return 1; }
  echo 'WARNING: this removes the Pelican Docker stack and its deployment directory. Back up /opt/pelican/pelican.env and database data first.'
  read -r -p 'Uninstall Pelican and move its deployment/data directory to backup? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  docker stack rm pelican 2>/dev/null || true
  sleep 3
  local backup="/root/hero-cloud-backups/pelican-$(date +%Y%m%d-%H%M%S)"
  install -d -m 0700 "$(dirname "$backup")"
  mv /opt/pelican "$backup"
  echo "Stack removed. Deployment/data directory preserved at: $backup"
}
pelican_status(){
  if [[ -d /opt/pelican ]]; then
    docker stack services pelican 2>/dev/null || true
    echo 'Deployment directory: /opt/pelican'
  else echo 'Pelican Panel: NOT FOUND'; fi
}

pufferpanel_manager(){ manager_action 'PUFFERPANEL' pufferpanel_install pufferpanel_update pufferpanel_uninstall pufferpanel_status; }
pufferpanel_install(){
  . /etc/os-release
  case "${ID:-}:${VERSION_ID:-}" in
    ubuntu:22.04|ubuntu:24.04|debian:11) ;;
    *) echo "PufferPanel docs list Ubuntu 22.04/24.04 and Debian 10/11 as supported. This host is ${PRETTY_NAME:-unknown}; stopping rather than forcing an unsupported install."; return 1 ;;
  esac
  apt-get update
  apt-get install -y curl gnupg apt-transport-https ca-certificates
  install -d -m 0755 /etc/apt/keyrings
  curl -fsSL https://packagecloud.io/pufferpanel/pufferpanel/gpgkey | gpg --dearmor --yes -o /etc/apt/keyrings/pufferpanel.gpg
  cat > /etc/apt/sources.list.d/pufferpanel.sources <<'EOF'
X-Repolib-Name: PufferPanel
Types: deb
URIs: https://packagecloud.io/pufferpanel/pufferpanel/any/
Suites: any
Components: main
Signed-By: /etc/apt/keyrings/pufferpanel.gpg
EOF
  apt-get update
  apt-get install -y pufferpanel
  systemctl enable --now pufferpanel
  echo
  echo 'Create the first administrator account now:'
  pufferpanel user add
  echo 'PufferPanel should be available on port 8080. Configure HTTPS/reverse proxy before production use.'
}
pufferpanel_update(){
  command -v pufferpanel >/dev/null 2>&1 || { echo 'PufferPanel is not installed.'; return 1; }
  apt-get update && apt-get install --only-upgrade -y pufferpanel
  systemctl restart pufferpanel
}
pufferpanel_uninstall(){
  dpkg -s pufferpanel >/dev/null 2>&1 || { echo 'PufferPanel is not installed.'; return 1; }
  echo 'This removes the PufferPanel package. Configuration and server data directories are preserved.'
  read -r -p 'Uninstall PufferPanel package? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  systemctl disable --now pufferpanel 2>/dev/null || true
  apt-get purge -y pufferpanel
  echo 'PufferPanel package removed. /etc/pufferpanel and /var/lib/pufferpanel were preserved.'
}
pufferpanel_status(){
  if dpkg -s pufferpanel >/dev/null 2>&1; then systemctl --no-pager --full status pufferpanel || true; else echo 'PufferPanel: NOT INSTALLED'; fi
}

crafty_manager(){ manager_action 'CRAFTY CONTROLLER' crafty_install crafty_update crafty_uninstall crafty_status; }
crafty_install(){
  command -v git >/dev/null 2>&1 || { apt-get update && apt-get install -y git; }
  if [[ -d /var/opt/minecraft/crafty ]]; then echo 'Crafty directory already exists. Choose Update instead.'; return 1; fi
  local tmp
  tmp="$(mktemp -d)"
  git clone --depth 1 https://gitlab.com/crafty-controller/crafty-installer-4.0.git "$tmp/crafty-installer-4.0" || { rm -rf "$tmp"; return 1; }
  (cd "$tmp/crafty-installer-4.0" && bash ./install_crafty.sh)
  local rc=$?
  rm -rf "$tmp"
  return "$rc"
}
crafty_update(){
  [[ -x /var/opt/minecraft/crafty/update_crafty.sh ]] || { echo 'Crafty updater not found. Is Crafty installed with the official installer?'; return 1; }
  systemctl stop crafty 2>/dev/null || true
  runuser -u crafty -- /var/opt/minecraft/crafty/update_crafty.sh
  systemctl start crafty 2>/dev/null || true
}
crafty_uninstall(){
  [[ -d /var/opt/minecraft/crafty ]] || { echo 'Crafty directory not found.'; return 1; }
  echo 'This stops Crafty and preserves its files/servers in a dated backup directory.'
  read -r -p 'Uninstall Crafty and move its files to backup? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  systemctl disable --now crafty 2>/dev/null || true
  local backup="/root/hero-cloud-backups/crafty-$(date +%Y%m%d-%H%M%S)"
  install -d -m 0700 "$(dirname "$backup")"
  mv /var/opt/minecraft/crafty "$backup"
  echo "Crafty files preserved at: $backup. Review the crafty service account and unit file manually."
}
crafty_status(){
  if [[ -d /var/opt/minecraft/crafty ]]; then systemctl --no-pager --full status crafty 2>/dev/null || true; echo 'Crafty files: FOUND'; else echo 'Crafty Controller: NOT FOUND'; fi
}

featherpanel_manager(){ manager_action 'FEATHERPANEL' featherpanel_install featherpanel_update featherpanel_uninstall featherpanel_status; }
featherpanel_install(){
  if [[ -d /opt/featherpanel || -f /usr/local/bin/featherpanel ]]; then echo 'A possible FeatherPanel installation already exists. Check Status first.'; return 0; fi
  echo 'FeatherPanel official interactive installer will run as root.'
  echo 'Supported OS listed by its docs include Ubuntu 22.04/24.04 and Debian 11/12/13.'
  read -r -p 'Continue with official installer? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  local tmp rc
  tmp="$(mktemp)"
  if ! curl -fsSL https://get.featherpanel.com/installer.sh -o "$tmp"; then rm -f "$tmp"; echo 'Download failed.'; return 0; fi
  echo 'Downloaded official installer. Review source: https://featherpanel.com/docs/'
  if bash "$tmp"; then rc=0; else rc=$?; fi
  rm -f "$tmp"
  (( rc == 0 )) || echo "FeatherPanel installer exited with code $rc."
  return 0
}
featherpanel_update(){
  [[ -d /var/www/featherpanel || -d /opt/featherpanel || -x /usr/local/bin/featherpanel ]] || { echo 'FeatherPanel installation not detected.'; return 1; }
  echo 'The official installer will update the FeatherPanel panel. Back up first; migrations may change the database.'
  read -r -p 'Run official FeatherPanel panel update? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  local tmp rc
  tmp="$(mktemp)"
  curl -fsSL https://get.featherpanel.com/installer.sh -o "$tmp" || { rm -f "$tmp"; echo 'Download failed.'; return 1; }
  if env FP_COMPONENT=panel FP_ACTION=update bash "$tmp"; then rc=0; else rc=$?; fi
  rm -f "$tmp"
  return "$rc"
}
featherpanel_uninstall(){
  [[ -d /var/www/featherpanel || -d /opt/featherpanel || -x /usr/local/bin/featherpanel ]] || { echo 'FeatherPanel installation not detected.'; return 1; }
  echo 'WARNING: the official FeatherPanel panel uninstaller can delete Docker volumes and panel data.'
  echo 'Back up anything needed before continuing. Wings/Quilld may be separate components.'
  read -r -p 'Run official FeatherPanel panel uninstall? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  local tmp rc
  tmp="$(mktemp)"
  curl -fsSL https://get.featherpanel.com/installer.sh -o "$tmp" || { rm -f "$tmp"; echo 'Download failed.'; return 1; }
  if env FP_COMPONENT=panel FP_ACTION=uninstall bash "$tmp"; then rc=0; else rc=$?; fi
  rm -f "$tmp"
  return "$rc"
}

featherpanel_status(){
  local found=0
  for svc in featherpanel featherwings feather-quilld; do
    if systemctl list-unit-files "${svc}.service" --no-legend 2>/dev/null | grep -q .; then systemctl --no-pager --full status "${svc}.service" 2>/dev/null | sed -n '1,14p' || true; found=1; fi
  done
  [[ -d /opt/featherpanel ]] && { echo 'Found /opt/featherpanel'; found=1; }
  (( found )) || echo "No known FeatherPanel path/service detected. Check the installer selected paths."
}

mcsm_manager(){ manager_action 'MCSMANAGER' mcsm_install mcsm_update mcsm_uninstall mcsm_status; }
mcsm_install(){
  if systemctl list-unit-files mcsm-web.service --no-legend 2>/dev/null | grep -q . || [[ -d /opt/mcsmanager ]]; then echo 'MCSManager already appears to be installed. Choose Status or Update.'; return 0; fi
  echo 'MCSManager official Linux setup script will be downloaded and run as root.'
  echo 'The official script installs the web and daemon services.'
  read -r -p 'Continue? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  local tmp rc
  tmp="$(mktemp)"
  if ! curl -fsSL https://script.mcsmanager.com/setup.sh -o "$tmp"; then rm -f "$tmp"; echo 'Download failed.'; return 0; fi
  if bash "$tmp"; then rc=0; else rc=$?; fi
  rm -f "$tmp"
  (( rc == 0 )) || echo "MCSManager installer exited with code $rc."
  return 0
}
mcsm_update(){
  if ! systemctl list-unit-files mcsm-web.service --no-legend 2>/dev/null | grep -q .; then echo 'MCSManager one-click service installation not detected.'; return 0; fi
  echo 'Official updater is the same setup script; back up /opt/mcsmanager/web/data and daemon/data first.'
  read -r -p 'Have you made backups and continue? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  local tmp rc
  tmp="$(mktemp)"
  if ! curl -fsSL https://script.mcsmanager.com/setup.sh -o "$tmp"; then rm -f "$tmp"; echo 'Download failed.'; return 0; fi
  if bash "$tmp"; then rc=0; else rc=$?; fi
  rm -f "$tmp"
  (( rc == 0 )) || echo "MCSManager updater exited with code $rc."
  return 0
}
mcsm_uninstall(){
  local found=0
  systemctl list-unit-files mcsm-web.service mcsm-daemon.service --no-legend 2>/dev/null | grep -q . && found=1
  [[ -d /opt/mcsmanager ]] && found=1
  (( found )) || { echo 'MCSManager installation not detected.'; return 1; }
  echo 'WARNING: this removes /opt/mcsmanager, including data stored inside that directory.'
  echo 'Back up server files/configuration first. Other locations and shared Node.js packages are not removed.'
  read -r -p 'Completely remove the MCSManager installation directory and services? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }
  systemctl disable --now mcsm-web.service mcsm-daemon.service 2>/dev/null || true
  rm -f /etc/systemd/system/mcsm-web.service /etc/systemd/system/mcsm-daemon.service
  systemctl daemon-reload
  rm -rf -- /opt/mcsmanager
  ok 'MCSManager services and /opt/mcsmanager removed.'
}

mcsm_status(){
  systemctl --no-pager --full status mcsm-web.service mcsm-daemon.service 2>/dev/null | sed -n '1,45p' || true
  [[ -d /opt/mcsmanager ]] && echo 'Install directory: /opt/mcsmanager' || true
  echo 'Default web port documented by MCSManager: 23333; daemon port: 24444.'
}

vps_panel_menu(){
  while true; do
    clear 2>/dev/null || true
    printf '\n%b╔════════════════════════════════════════════════════════════════════╗%b\n' "$HOTPURPLE" "$NC"
    printf '%b║%b                 %bH E R O   C L O U D   V 1%b                     %b║%b\n' "$HOTPURPLE" "$NC" "$CYAN" "$NC" "$HOTPURPLE" "$NC"
    printf '%b║%b                 %bV P S   P A N E L   C E N T E R%b               %b║%b\n' "$HOTPURPLE" "$NC" "$LILAC" "$NC" "$HOTPURPLE" "$NC"
    printf '%b╚════════════════════════════════════════════════════════════════════╝%b\n\n' "$HOTPURPLE" "$NC"
    printf '%b  ┌─ VIRTUALIZATION & VPS PLATFORMS ─────────────────────────────────┐%b\n' "$LILAC" "$NC"
    printf '  %b[01]%b  %bIncus%b                 %b— LXC / system containers + VMs%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[02]%b  %bProxmox VE — COMING SOON%b  %b— KVM + LXC hypervisor%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[03]%b  %bOpenNebula — COMING SOON%b  %b— Cloud / multi-node manager%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[04]%b  %bVirtualizor — COMING SOON%b %b— Commercial VPS control panel%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[05]%b  %bSolusVM — COMING SOON%b    %b— Commercial VPS control panel%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[06]%b  %bVirtFusion — COMING SOON%b %b— Commercial VPS control panel%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[07]%b  %bOpenStack — COMING SOON%b  %b— Private cloud platform%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[08]%b  %bApache CloudStack — COMING SOON%b %b— IaaS cloud platform%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[09]%b  %bXCP-ng — COMING SOON%b     %b— Xen-based hypervisor%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[10]%b  %bXen Orchestra — COMING SOON%b %b— XCP-ng management interface%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[11]%b  %bHarvester — COMING SOON%b %b— HCI / Kubernetes virtualization%b\n\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '  %b[12]%b  %boVirt — COMING SOON%b     %b— KVM virtualization manager%b\n' "$CYAN" "$NC" "$GREEN" "$NC" "$DIM" "$NC"
    printf '%b  └─────────────────────────────────────────────────────────────────┘%b\n\n' "$LILAC" "$NC"
    printf '  %b[00]%b  %bBack to Panel Center%b\n\n' "$WHITE" "$NC" "$DIM" "$NC"
    printf '%b━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━%b\n' "$LILAC" "$NC"
    read -r -p '  Select VPS Panel Number: ' v
    case "$v" in
      1|01) incus_manager ;;
      2|02) coming_soon 'PROXMOX VE INSTALLER' ;;
      3|03) coming_soon 'OPENNEBULA INSTALLER' ;;
      4|04) coming_soon 'VIRTUALIZOR INSTALLER — LICENSE REQUIRED' ;;
      5|05) coming_soon 'SOLUSVM INSTALLER — LICENSE REQUIRED' ;;
      6|06) coming_soon 'VIRTFUSION INSTALLER — LICENSE REQUIRED' ;;
      7|07) coming_soon 'OPENSTACK DEPLOYMENT' ;;
      8|08) coming_soon 'APACHE CLOUDSTACK INSTALLER' ;;
      9|09) coming_soon 'XCP-NG DEPLOYMENT' ;;
      10) coming_soon 'XEN ORCHESTRA INSTALLER' ;;
      11) coming_soon 'HARVESTER DEPLOYMENT' ;;
      12) coming_soon 'OVIRT INSTALLER' ;;
      0|00) return 0 ;;
      *) echo 'Invalid option.'; sleep 1 ;;
    esac
  done
}

incus_uninstall(){
  local installed=0
  command -v incus >/dev/null 2>&1 && installed=1
  dpkg -s incus incus-client >/dev/null 2>&1 && installed=1
  (( installed )) || { echo 'Incus installation not detected.'; return 1; }
  echo 'DANGER: this removes Incus packages AND all Incus instances, snapshots, images and storage data on this host.'
  echo 'Export anything you need before proceeding. This cannot be undone.'
  read -r -p 'Permanently uninstall Incus and erase its local data? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled. No Incus data was removed.'; return 0; }
  if command -v incus >/dev/null 2>&1; then incus admin shutdown 2>/dev/null || true; fi
  systemctl disable --now incus.service incus.socket incus-user.service 2>/dev/null || true
  if command -v snap >/dev/null 2>&1 && snap list incus >/dev/null 2>&1; then snap remove incus --purge || return 1; fi
  apt-get purge -y incus incus-client incus-base 2>/dev/null || true
  rm -rf -- /var/lib/incus /var/log/incus /etc/incus
  systemctl daemon-reload
  ok 'Incus packages and local instance data removed.'
}

incus_manager(){
  local a
  while true; do
    echo
    echo 'INCUS MANAGER: [1] Install — COMING SOON [2] Update [3] Status [4] Uninstall [0] Back'
    read -r -p 'Choose: ' a
    case "$a" in
      1) coming_soon 'INCUS AUTOMATIC INSTALLER' ;;
      2) apt-get update && apt-get install --only-upgrade -y incus incus-client 2>/dev/null || echo 'Incus package upgrade unavailable from configured repositories.'; read -r -p 'Press Enter...' _ ;;
      3) incus version 2>/dev/null || echo 'Incus is not installed.'; incus info 2>/dev/null || true; read -r -p 'Press Enter...' _ ;;
      4) incus_uninstall; read -r -p 'Press Enter...' _ ;;
      0) return 0 ;;
      *) echo 'Invalid option.' ;;
    esac
  done
}

vps_menu(){
  clear 2>/dev/null || true
  big_panel_header 'LXC VPS CREATOR' 'REAL INCUS CONTAINER DEPLOYMENT'
  command -v incus >/dev/null 2>&1 || {
    echo 'Incus is not installed. This VPS module creates real Incus/LXC containers (not KVM VMs).'
    echo 'Install and initialize Incus first, then open this option again.'
    read -r -p 'Press Enter to return...' _; return 0;
  }
  incus info >/dev/null 2>&1 || {
    echo 'Incus server is not ready. Run: incus admin init'
    read -r -p 'Press Enter to return...' _; return 0;
  }
  incus storage list --format csv 2>/dev/null | grep -q . || {
    echo 'No Incus storage pool found. Configure storage with: incus admin init'
    read -r -p 'Press Enter to return...' _; return 0;
  }
  incus network list --format csv 2>/dev/null | grep -q . || {
    echo 'No Incus network found. Configure a managed bridge with: incus admin init'
    read -r -p 'Press Enter to return...' _; return 0;
  }

  big_panel_header 'SELECT VPS OPERATING SYSTEM' 'CHOOSE YOUR LINUX IMAGE'
  printf '  %b[01]  UBUNTU 24.04 LTS%b\n' "$LILAC" "$NC"
  printf '  %b[02]  UBUNTU 22.04 LTS%b\n' "$LILAC" "$NC"
  printf '  %b[03]  DEBIAN 13%b\n' "$LILAC" "$NC"
  printf '  %b[04]  DEBIAN 12%b\n' "$LILAC" "$NC"
  printf '  %b[00]  BACK TO HOME%b\n\n' "$WHITE" "$NC"
  read -r -p 'OS: ' os_choice
  case "$os_choice" in
    1) image='images:ubuntu/24.04' ;;
    2) image='images:ubuntu/22.04' ;;
    3) image='images:debian/13' ;;
    4) image='images:debian/12' ;;
    0) return 0 ;;
    *) echo 'Invalid OS selection.'; read -r -p 'Press Enter...' _; return 0 ;;
  esac

  read -r -p 'VPS name (letters, numbers, hyphen): ' name
  [[ "$name" =~ ^[a-zA-Z0-9][a-zA-Z0-9-]{1,30}$ ]] || { echo 'Invalid VPS name.'; read -r -p 'Press Enter...' _; return 0; }
  if incus list --format csv -c n | grep -Fxq "$name"; then
    echo 'That VPS name already exists.'; read -r -p 'Press Enter...' _; return 0
  fi
  read -r -p 'RAM in GiB (e.g. 2): ' ram
  [[ "$ram" =~ ^[1-9][0-9]?$ ]] || { echo 'Enter RAM as a whole number from 1 to 99 GiB.'; read -r -p 'Press Enter...' _; return 0; }
  read -r -p 'CPU cores (e.g. 2): ' cpu
  [[ "$cpu" =~ ^[1-9][0-9]?$ ]] || { echo 'Enter CPU cores as a whole number from 1 to 99.'; read -r -p 'Press Enter...' _; return 0; }

  echo
  printf 'OS: %s\nName: %s\nRAM: %s GiB\nCPU: %s cores\n' "$image" "$name" "$ram" "$cpu"
  echo 'This creates an Incus/LXC container, not a KVM virtual machine.'
  read -r -p 'Create and start this VPS? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; read -r -p 'Press Enter...' _; return 0; }

  info 'Creating and starting the LXC VPS...'
  if ! incus init "$image" "$name"; then
    echo 'VPS creation failed. Check Incus image access and storage.'
    read -r -p 'Press Enter...' _; return 0
  fi
  if ! incus config set "$name" limits.memory "${ram}GiB" ||
     ! incus config set "$name" limits.cpu "$cpu"; then
    echo 'Could not apply resource limits. Removing the incomplete VPS.'
    incus delete -f "$name" >/dev/null 2>&1 || true
    read -r -p 'Press Enter...' _; return 0
  fi
  if ! incus start "$name"; then
    echo 'VPS was created but could not start. It has been left stopped for inspection.'
    read -r -p 'Press Enter...' _; return 0
  fi
  ok "VPS $name is running."
  echo
  echo 'Container IP address:'
  incus list "$name" --format table
  echo
  echo 'Root access (opens a root shell inside the VPS):'
  printf '  incus exec %q -- bash\n' "$name"
  echo
  echo 'Note: the default Incus bridge usually provides a private/NAT IP, not a public IPv4.'
  echo 'Public access requires a routed IP or explicit network/port configuration.'
  read -r -p 'Press Enter to return to dashboard...' _
}

module_notice(){
  local name="$1"
  printf '\n%b%s%b\n' "$CYAN" "$name" "$NC"
  echo 'This menu entry is displayed in the Hero Cloud dashboard, but its module is not implemented in this installer build yet.'
  echo 'No changes were made to your server.'
  read -r -p 'Press Enter to return to dashboard...' _
}

install_upstream(){
  local action="$1" tmp domain admin_user admin_pass first_name last_name email server_ip resolved_ip
  tmp="$(mktemp /tmp/hero-cloud-upstream.XXXXXX.sh)"
  trap 'rm -f "$tmp"' RETURN

  if [[ "$action" == "0" || "$action" == "2" ]]; then
    echo
    read -r -p 'Panel domain (e.g. panel.example.com): ' domain
    [[ "$domain" =~ ^([A-Za-z0-9]([A-Za-z0-9-]{0,61}[A-Za-z0-9])?\.)+[A-Za-z]{2,}$ ]] || die 'Invalid domain name.'
    read -r -p 'Admin username / ID: ' admin_user
    [[ "$admin_user" =~ ^[A-Za-z0-9][A-Za-z0-9._-]{1,189}[A-Za-z0-9]$ ]] || die 'Admin username must be 3-191 characters and use letters, numbers, dots, dashes or underscores.'
    read -r -s -p 'Admin password: ' admin_pass; echo
    [[ ${#admin_pass} -ge 10 ]] || die 'Use an admin password with at least 10 characters.'
    read -r -p 'Admin first name: ' first_name
    [[ -n "$first_name" ]] || die 'First name cannot be empty.'
    read -r -p 'Admin last name: ' last_name
    [[ -n "$last_name" ]] || die 'Last name cannot be empty.'
    read -r -p 'Admin email: ' email
    [[ "$email" =~ ^[^[:space:]@]+@[^[:space:]@]+\.[^[:space:]@]+$ ]] || die 'Invalid email address.'

    server_ip="$(curl -4fsS --max-time 10 https://api.ipify.org || true)"
    [[ "$server_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || die 'Could not detect public IPv4.'
    resolved_ip="$(getent ahostsv4 "$domain" | awk 'NR==1 {print $1}')"
    [[ -n "$resolved_ip" && "$resolved_ip" == "$server_ip" ]] || die "DNS for $domain must resolve directly to this server ($server_ip) before installation. Disable Cloudflare proxy and point its A record to this IP."
  fi

  apt-get update -y
  apt-get install -y curl ca-certificates python3 dnsutils
  info 'Downloading the upstream Pterodactyl installer...'
  curl -fsSL 'https://raw.githubusercontent.com/pterodactyl-installer/pterodactyl-installer/master/install.sh' -o "$tmp"

  grep -Fq 'read -r action' "$tmp" || die 'Upstream installer menu changed; stopping safely instead of guessing.'
  grep -Fq 'output "What would you like to do?"' "$tmp" || die 'Upstream installer menu layout changed; stopping safely instead of guessing.'
  python3 - "$tmp" "$action" <<'PY_PATCH'
import pathlib, re, sys
p = pathlib.Path(sys.argv[1])
action = sys.argv[2]
text = p.read_text()
pattern = re.compile(r'  output "What would you like to do\\?"\n.*?  read -r action\n', re.S)
updated, count = pattern.subn(f'  action={action}\n', text, count=1)
if count != 1:
    raise SystemExit('Could not safely replace the upstream menu block.')
p.write_text(updated)
PY_PATCH

  export PANEL_MAJOR_VERSION=1
  if [[ "$action" == "0" || "$action" == "2" ]]; then
    info 'Configuration complete. Press Y once to start the automated installation.'
    read -r -p 'Start installation? [Y/N]: ' confirm
    [[ "$confirm" =~ ^[Yy]$ ]] || { ok 'Installation cancelled.'; return 0; }

    # Feed safe defaults to the upstream installer's remaining prompts:
    # default DB name/user/password/timezone, supplied email/admin identity/domain,
    # enable UFW + Let's Encrypt, agree to its IP check, keep telemetry default,
    # and confirm the final install. DNS is pre-validated above, so the
    # dangerous "proceed with mismatched DNS" prompt must never be accepted.
    printf '\n\n\n\n%s\n\n%s\n%s\n%s\n%s\n%s\ny\ny\ny\n\ny\n' \
      "$email" "$admin_user" "$first_name" "$last_name" "$admin_pass" "$domain" |
      bash "$tmp"
  else
    bash "$tmp"
  fi
}


node_setup(){
  local panel_url node_id config_path
  echo
  read -r -p 'Panel URL (e.g. https://panel.example.com): ' panel_url
  [[ "$panel_url" =~ ^https://[A-Za-z0-9.-]+(:[0-9]+)?/?$ ]] || {
    echo 'Use a valid HTTPS panel URL.'; read -r -p 'Press Enter...' _; return 0;
  }
  read -r -p 'Node ID (shown in Panel Admin > Nodes): ' node_id
  [[ "$node_id" =~ ^[0-9]+$ ]] || {
    echo 'Node ID must be numeric.'; read -r -p 'Press Enter...' _; return 0;
  }
  echo
  echo 'Create the Node in your Panel first, then use Configuration > Generate Token/Configuration.'
  echo 'Save the generated Wings config.yml on this server. It contains private credentials; do not share it.'
  read -r -p 'Full path to generated config.yml: ' config_path
  [[ -f "$config_path" && -r "$config_path" ]] || {
    echo 'Cannot read that config file.'; read -r -p 'Press Enter...' _; return 0;
  }
  grep -Eq '^[[:space:]]*token_id:' "$config_path" &&
  grep -Eq '^[[:space:]]*token:' "$config_path" &&
  grep -Eq '^[[:space:]]*remote:' "$config_path" || {
    echo 'This does not look like a generated Wings config.yml (token_id/token/remote missing).'
    read -r -p 'Press Enter...' _; return 0;
  }
  echo
  echo "Panel: $panel_url"
  echo "Node ID: $node_id"
  echo "Config: $config_path"
  echo 'The generated config includes the actual node credentials.'
  read -r -p 'Install Wings and apply this Node configuration? [Y/N]: ' confirm
  [[ "$confirm" =~ ^[Yy]$ ]] || { echo 'Cancelled.'; return 0; }

  install_upstream 1
  apt-get install -y ca-certificates curl
  install -d -m 0755 /etc/pterodactyl
  install -m 0600 "$config_path" /etc/pterodactyl/config.yml
  systemctl enable wings >/dev/null 2>&1 || true
  if systemctl restart wings; then
    sleep 2
    if systemctl is-active --quiet wings; then
      ok "Wings service is running for Node ID $node_id."
      echo "Check the node in Panel: $panel_url"
    else
      echo 'Wings service did not become active. Recent logs:'
      journalctl -u wings -n 35 --no-pager || true
    fi
  else
    echo 'Could not restart Wings. Check the service logs:'
    journalctl -u wings -n 35 --no-pager || true
  fi
  read -r -p 'Press Enter to return...' _
}

wings_menu(){
  local w
  while true; do
    clear 2>/dev/null || true
    big_panel_header 'WINGS & NODE CONTROL CENTER' 'PTERODACTYL WINGS INSTALLATION AND NODE CONFIGURATION'
    printf '  %b[01]  INSTALL PTERODACTYL WINGS%b\n\n' "$LILAC" "$NC"
    printf '  %b[02]  NODE SETUP — APPLY GENERATED NODE CONFIG%b\n\n' "$LILAC" "$NC"
    printf '  %b[00]  BACK TO HOME%b\n\n' "$WHITE" "$NC"
    read -r -p '  SELECT OPTION NUMBER: ' w
    case "$w" in
      1|01) install_upstream 1; read -r -p 'Press Enter to return...' _ ;;
      2|02) node_setup ;;
      0|00) return 0 ;;
      *) echo 'Invalid option.'; sleep 1 ;;
    esac
  done
}

theme_menu(){
  local panel_dir id
  panel_dir='/var/www/pterodactyl'
  if [[ ! -f "$panel_dir/artisan" ]] || ! (cd "$panel_dir" && php artisan list --raw 2>/dev/null | grep -q '^p:theme:apply$'); then
    echo
    coming_soon 'THEME STUDIO — REQUIRES PTERODACTYL PANEL 2.0+' 
    return 0
  fi
  install -d -m 0755 "$panel_dir/themes"
  while true; do
    clear 2>/dev/null || true
    printf '%b╔════════════ HERO CLOUD V1 ════════════╗%b\n' "$CYAN" "$NC"
    printf '%b          THEME COLOR STUDIO%b\n\n' "$PURPLE" "$NC"
    printf '  [1] Obsidian / Cyan\n  [2] Ocean / Blue\n  [3] Forest / Green\n  [4] Crimson / Red\n  [5] Royal / Purple\n  [6] Reset to Default\n  [0] Back\n\n'
    read -r -p 'Select Theme: ' id
    case "$id" in
      1) id='hero-obsidian'; theme_create "$panel_dir" "$id" '#111827' '#22d3ee' '#e5e7eb' ;;
      2) id='hero-ocean'; theme_create "$panel_dir" "$id" '#0b1b33' '#38bdf8' '#e0f2fe' ;;
      3) id='hero-forest'; theme_create "$panel_dir" "$id" '#10251b' '#34d399' '#ecfdf5' ;;
      4) id='hero-crimson'; theme_create "$panel_dir" "$id" '#2a1018' '#fb7185' '#fff1f2' ;;
      5) id='hero-royal'; theme_create "$panel_dir" "$id" '#21143a' '#c084fc' '#f3e8ff' ;;
      6) (cd "$panel_dir" && php artisan p:theme:reset); read -r -p 'Press Enter...' _; continue ;;
      0) return 0 ;;
      *) echo 'Invalid option.'; sleep 1; continue ;;
    esac
    if (cd "$panel_dir" && php artisan p:theme:apply "$id"); then
      ok "Theme applied: $id"
    else
      echo 'Theme apply failed. Review the panel version and artisan output.'
    fi
    read -r -p 'Press Enter to return to themes...' _
  done
}

theme_create(){
  local root="$1" id="$2" bg="$3" primary="$4" fg="$5" dir
  dir="$root/themes/$id"
  install -d -m 0755 "$dir"
  cat > "$dir/theme.json" <<EOF
{
  "id": "$id",
  "name": "$id",
  "version": "1.0.0"
}
EOF
  cat > "$dir/tokens.css" <<EOF
.dark {
  --background: $bg;
  --card: color-mix(in srgb, $bg 88%, white);
  --primary: $primary;
  --accent: $primary;
  --foreground: $fg;
  --card-foreground: $fg;
  --radius: 0.65rem;
}
EOF
}

cloudflare_dns_connect(){
  apt-get update -y
  apt-get install -y curl jq ca-certificates
  local server_ip token zone_response zone_count zone_domain zone_id records record_id payload result
  echo
  # The only user input in this option is the Cloudflare API token.
  read -r -s -p 'Cloudflare API Token (input hidden): ' token; echo
  [[ -n "$token" ]] || die 'API token cannot be empty.'

  server_ip="$(curl -4fsS --max-time 10 https://api.ipify.org || true)"
  [[ "$server_ip" =~ ^([0-9]{1,3}\.){3}[0-9]{1,3}$ ]] || { unset token; die 'Could not detect this server IPv4. Check outbound internet access.'; }
  info "Detected server IPv4: $server_ip"
  info 'Checking Cloudflare token and discovering accessible zones...'

  zone_response="$(curl -fsS --get 'https://api.cloudflare.com/client/v4/zones' \
    -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
    --data-urlencode 'status=active' --data-urlencode 'per_page=50')" || { unset token; die 'Cloudflare API request failed. Check token validity and permissions.'; }
  [[ "$(jq -r '.success' <<<"$zone_response")" == true ]] || { local api_error; api_error="$(jq -r '[.errors[]?.message] | join(", ")' <<<"$zone_response")"; unset token; die "Cloudflare rejected the token: $api_error"; }

  zone_count="$(jq '.result | length' <<<"$zone_response")"
  [[ "$zone_count" -gt 0 ]] || { unset token; die 'No active Cloudflare zones are accessible. Token needs Zone:Read and DNS:Edit permissions.'; }
  # Do not guess which domain to modify when the token can access multiple zones.
  [[ "$zone_count" -eq 1 ]] || { unset token; die "This token can access $zone_count zones. For safe token-only setup, create a Cloudflare API token restricted to ONE zone, with Zone:Read and DNS:Edit permissions, then run option 3 again."; }

  zone_domain="$(jq -r '.result[0].name' <<<"$zone_response")"
  zone_id="$(jq -r '.result[0].id' <<<"$zone_response")"
  [[ -n "$zone_id" && -n "$zone_domain" ]] || { unset token; die 'Could not identify the Cloudflare zone.'; }
  info "Automatically selected zone: $zone_domain"
  info "This will create/update the root A record for $zone_domain to $server_ip with proxy disabled."
  read -r -p 'Apply this DNS change? [Y/N]: ' dns_confirm
  [[ "$dns_confirm" =~ ^[Yy]$ ]] || { unset token; ok 'DNS change cancelled; no records modified.'; return 0; }

  records="$(curl -fsS --get "https://api.cloudflare.com/client/v4/zones/$zone_id/dns_records" \
    -H "Authorization: Bearer $token" -H 'Content-Type: application/json' \
    --data-urlencode 'type=A' --data-urlencode "name=$zone_domain")" || { unset token; die 'Could not read DNS records. Token needs DNS:Edit permission.'; }
  [[ "$(jq -r '.success' <<<"$records")" == true ]] || { unset token; die 'Cloudflare could not list DNS records.'; }
  record_id="$(jq -r --arg n "$zone_domain" '.result[] | select(.name==$n and .type=="A") | .id' <<<"$records" | head -n1)"
  payload="$(jq -n --arg name "$zone_domain" --arg content "$server_ip" '{type:"A",name:$name,content:$content,ttl:1,proxied:false}')"
  if [[ -n "$record_id" ]]; then
    result="$(curl -fsS -X PUT "https://api.cloudflare.com/client/v4/zones/$zone_id/dns_records/$record_id" \
      -H "Authorization: Bearer $token" -H 'Content-Type: application/json' --data "$payload")" || { unset token; die 'DNS record update failed.'; }
  else
    result="$(curl -fsS -X POST "https://api.cloudflare.com/client/v4/zones/$zone_id/dns_records" \
      -H "Authorization: Bearer $token" -H 'Content-Type: application/json' --data "$payload")" || { unset token; die 'DNS record creation failed.'; }
  fi
  unset token
  [[ "$(jq -r '.success' <<<"$result")" == true ]] || die "Cloudflare DNS operation failed: $(jq -r '[.errors[]?.message] | join(", ")' <<<"$result")"
  ok "DNS A record connected: $zone_domain -> $server_ip (DNS-only)."
  echo 'Only the root-domain A record was created/updated. DNS propagation may take a little time.'
}

cloudflare_tunnel_connect(){
  local token
  if ! command -v cloudflared >/dev/null 2>&1; then
    info 'Installing Cloudflare Tunnel client...'
    install -d -m 0755 /usr/share/keyrings
    curl -fsSL https://pkg.cloudflare.com/cloudflare-main.gpg | gpg --dearmor --yes -o /usr/share/keyrings/cloudflare-main.gpg
    printf 'deb [signed-by=/usr/share/keyrings/cloudflare-main.gpg] https://pkg.cloudflare.com/cloudflared any main\n' > /etc/apt/sources.list.d/cloudflared.list
    apt-get update -y
    apt-get install -y cloudflared
  fi
  echo
  read -r -s -p '  ENTER CLOUDFLARE TUNNEL TOKEN (HIDDEN): ' token
  echo
  [[ -n "$token" ]] || { echo 'Token cannot be empty.'; return 1; }
  install -d -m 0700 /etc/cloudflared
  umask 077
  printf '%s' "$token" > /etc/cloudflared/tunnel-token
  unset token
  chmod 0600 /etc/cloudflared/tunnel-token
  cat > /etc/systemd/system/cloudflared.service <<'EOF'
[Unit]
Description=Cloudflare Tunnel
After=network-online.target
Wants=network-online.target
[Service]
Type=simple
User=root
ExecStart=/bin/sh -c 'exec /usr/bin/cloudflared tunnel --no-autoupdate run --token "$(cat /etc/cloudflared/tunnel-token)"'
Restart=on-failure
RestartSec=5s
[Install]
WantedBy=multi-user.target
EOF
  systemctl daemon-reload
  systemctl enable --now cloudflared
  if systemctl is-active --quiet cloudflared; then
    ok 'Cloudflare Tunnel connected. Token was not displayed.'
  else
    echo 'Tunnel service failed. Check: journalctl -u cloudflared -n 40'
    return 1
  fi
}

toolbox_menu(){
  local t
  while true; do
    clear 2>/dev/null || true
    big_panel_header 'DNS & TOKEN CONNECTION CENTER' 'CLOUDFLARE DNS AND TUNNEL TOKEN SETUP'
    printf '  %b[01]  CLOUDFLARE DNS API TOKEN CONNECT%b\n' "$LILAC" "$NC"
    printf '        Verify token, detect zone and configure DNS A record\n\n'
    printf '  %b[02]  CLOUDFLARE TUNNEL TOKEN CONNECT%b\n' "$LILAC" "$NC"
    printf '        Install cloudflared and start Tunnel automatically\n\n'
    printf '  %b[00]  BACK TO HOME%b\n\n' "$WHITE" "$NC"
    read -r -p '  SELECT OPTION NUMBER: ' t
    case "$t" in
      1|01) cloudflare_dns_connect; read -r -p 'Press Enter to return...' _ ;;
      2|02) cloudflare_tunnel_connect; read -r -p 'Press Enter to return...' _ ;;
      0|00) return 0 ;;
      *) echo 'Invalid option.'; sleep 1 ;;
    esac
  done
}

while true; do
  dashboard
  read -r -p 'Enter Option (0-9): ' choice
  case "$choice" in
    1) vps_menu ;;
    2) panel_menu ;;
    3) wings_menu ;;
    4) toolbox_menu ;;
    5) theme_menu ;;
    6) module_notice 'SYSTEM — COMING SOON' ;;
    7) module_notice 'CONTAINER — COMING SOON' ;;
    8) module_notice 'NEW MODULE — COMING SOON' ;;
    9) module_notice 'EXTRAS — COMING SOON' ;;
    0) printf '\n%bHero Cloud system menu closed.%b\n' "$GREEN" "$NC"; exit 0 ;;
    *) echo 'Invalid option. Choose 0-9.'; sleep 1 ;;
  esac
done
