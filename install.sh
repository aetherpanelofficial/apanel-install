#!/usr/bin/env bash

set -Eeuo pipefail

PANEL_INSTALLER_URL="${PANEL_INSTALLER_URL:-https://raw.githubusercontent.com/aetherpanelofficial/panel/main/installer.sh}"
DAEMON_INSTALLER_URL="${DAEMON_INSTALLER_URL:-https://raw.githubusercontent.com/aetherpanelofficial/daemon/main/installer.sh}"
HOMEPAGE_ARCHIVE_URL="${HOMEPAGE_ARCHIVE_URL:-https://raw.githubusercontent.com/aetherpanelofficial/homepage/main/homepage.zip}"
HOMEPAGE_INSTALLER_URL="${HOMEPAGE_INSTALLER_URL:-https://raw.githubusercontent.com/aetherpanelofficial/homepage/main/install.sh}"
PAYMENTER_ARCHIVE_URL="${PAYMENTER_ARCHIVE_URL:-https://raw.githubusercontent.com/aetherpanelofficial/billing/main/paymenter.zip}"
PAYMENTER_INSTALLER_URL="${PAYMENTER_INSTALLER_URL:-https://raw.githubusercontent.com/aetherpanelofficial/billing/main/install.sh}"

RED='\033[0;31m'
GREEN='\033[0;32m'
CYAN='\033[0;36m'
BOLD='\033[1m'
NC='\033[0m'

TMP_DIR=""

cleanup() {
    [[ -z "$TMP_DIR" || ! -d "$TMP_DIR" ]] || rm -rf -- "$TMP_DIR"
}
trap cleanup EXIT

log_ok() { printf "%b[OK]%b %s\n" "$GREEN" "$NC" "$1"; }
log_error() { printf "%b[ERROR]%b %s\n" "$RED" "$NC" "$1" >&2; }

gradient_text() {
    local text="$1"
    local i char
    local length=${#text}
    (( length == 0 )) && return

    for ((i = 0; i < length; i++)); do
        char="${text:i:1}"
        if (( i < length / 2 )); then
            printf "\033[38;2;%d;%d;%dm%s" "$((80 + i * 140 / (length > 1 ? length : 2)))" "$((100 + i * 100 / (length > 1 ? length : 2)))" "255" "$char"
        else
            printf "\033[38;2;%d;%d;%dm%s" "$((220 - (i - length / 2) * 100 / (length > 1 ? length : 2)))" "$((200 - (i - length / 2) * 80 / (length > 1 ? length : 2)))" "255" "$char"
        fi
    done
    printf "\033[0m"
}

gradient_line() {
    local text="$1"
    gradient_text "$text"
    printf "\n"
}

print_ascii_banner() {
    local a1="  #  " a2=" # # " a3="##### " a4="#   #" a5="#   #"
    local e1="##### " e2="#     " e3="##### " e4="#     " e5="##### "
    local t1="#####" t2="  #  " t3="  #  " t4="  #  " t5="  #  "
    local h1="#   #" h2="#   #" h3="##### " h4="#   #" h5="#   #"
    local r1="#### " r2="#   #" r3="#### " r4="#  # " r5="#   #"
    local p1="##### " p2="#   # " p3="####  " p4="#     " p5="#     "
    local n1="#   #" n2="##  #" n3="# # #" n4="#  ##" n5="#   #"
    local l1="#     " l2="#     " l3="#     " l4="#     " l5="##### "
    local -a banner=(
"${a1} ${e1} ${t1} ${h1} ${e1} ${r1} ${p1} ${a1} ${n1} ${e1} ${l1}"
"${a2} ${e2} ${t2} ${h2} ${e2} ${r2} ${p2} ${a2} ${n2} ${e2} ${l2}"
"${a3} ${e3} ${t3} ${h3} ${e3} ${r3} ${p3} ${a3} ${n3} ${e3} ${l3}"
"${a4} ${e4} ${t4} ${h4} ${e4} ${r4} ${p4} ${a4} ${n4} ${e4} ${l4}"
"${a5} ${e5} ${t5} ${h5} ${e5} ${r5} ${p5} ${a5} ${n5} ${e5} ${l5}"
""
"                   A E T H E R   P A N E L"
    )
    local line
    for line in "${banner[@]}"; do
        gradient_text "$line"
        printf "\n"
    done
}

loading_animation() {
    local frames='⠋⠙⠹⠸⠼⠴⠦⠧⠇⠏'
    local frame frame_index width=36 i p filled
    printf "\033[1;36m"
    gradient_line "Initializing AetherPanel Installer"
    printf "\033[0m\n"

    for ((i = 0; i <= width; i++)); do
        frame_index=$((i % 10))
        frame="${frames:frame_index:1}"
        filled=$i
        p=$((i * 100 / width))
        printf "\r  %b %3d%% " "$frame" "$p"
        printf "\033[38;2;80;180;255m["
        for ((filled = 0; filled < i; filled++)); do
            printf "━"
        done
        printf "\033[38;2;55;65;95m"
        for ((filled = i; filled < width; filled++)); do
            printf "━"
        done
        printf "\033[38;2;80;180;255m]\033[0m"
        sleep 0.025
    done
    printf "\r  ✓ 100%% "
    printf "\033[38;2;80;180;255m["
    for ((i = 0; i < width; i++)); do printf "━"; done
    printf "]\033[38;2;100;255;180m  Ready\033[0m\n\n"
    sleep 0.25
}

ensure_curl() {
    command -v curl >/dev/null 2>&1 && return

    if command -v apt-get >/dev/null 2>&1; then
        apt-get update -y
        apt-get install -y curl
    else
        log_error "curl is required."
        exit 1
    fi

    command -v curl >/dev/null 2>&1 || {
        log_error "curl installation failed."
        exit 1
    }
}

ensure_unzip() {
    command -v unzip >/dev/null 2>&1 && return

    if [[ "$EUID" -ne 0 ]] || ! command -v apt-get >/dev/null 2>&1; then
        log_error "unzip is required to install Homepage or Paymenter. Install unzip and retry as root."
        return 1
    fi

    apt-get update -y
    apt-get install -y unzip
    command -v unzip >/dev/null 2>&1 || {
        log_error "unzip installation failed."
        return 1
    }
}

download_installer() {
    local name="$1"
    local url="$2"
    local destination="$TMP_DIR/$name"

    printf "Downloading %s installer...\n" "$name"
    if ! curl -fsSL "$url" -o "$destination"; then
        log_error "Could not download $name installer from $url"
        return 1
    fi

    [[ -s "$destination" ]] || {
        log_error "Downloaded $name installer is empty."
        return 1
    }
    chmod 700 "$destination"
}

run_installer() {
    local name="$1"
    local script="$TMP_DIR/$name"

    download_installer "$name" "$2" || return 1

    case "$name" in
        panel)
            sed -i \
                -e 's#https://github\.com/aetherpanel/panel\.git#https://github.com/aetherpanelofficial/panel.git#g' \
                -e 's#https://github\.com/aetherpanel/panel#https://github.com/aetherpanelofficial/panel#g' \
                "$script"
            ;;
        daemon)
            sed -i \
                -e 's#https://github\.com/aetherpanel/daemon#https://github.com/aetherpanelofficial/daemon#g' \
                "$script"
            ;;
    esac

    log_ok "$name installer downloaded."
    printf "\nStarting $name installer...\n\n"
    GIT_TERMINAL_PROMPT=0 bash "$script"
}

run_archive_installer() {
    local name="$1" archive_url="$2" installer_url="$3" panel_dir="$4" homepage_dir="$5"
    local archive source_dir installer required

    ensure_unzip || return 1
    archive="$TMP_DIR/$name.zip"
    source_dir="$(mktemp -d "$TMP_DIR/$name-source.XXXXXX")"
    installer="$TMP_DIR/$name-installer.sh"

    printf 'Downloading %s release archive...\n' "$name"
    if ! curl -fsSL "$archive_url" -o "$archive"; then
        log_error "Could not download $name archive from $archive_url"
        return 1
    fi
    if ! unzip -tq "$archive"; then
        log_error "$name release archive is invalid or incomplete."
        return 1
    fi
    while IFS= read -r entry; do
        case "$entry" in
            /*|../*|*/../*|*/..|..|[A-Za-z]:*)
                log_error "$name release archive contains an unsafe path: $entry"
                return 1
                ;;
        esac
    done < <(unzip -Z1 "$archive")
    unzip -q "$archive" -d "$source_dir"

    case "$name" in
        homepage)
            for required in app.js package.json package-lock.json ecosystem.config.cjs public/site.css views/home.ejs; do
                [[ -s "$source_dir/$required" ]] || {
                    log_error "Homepage ZIP is missing required file: $required"
                    return 1
                }
            done
            ;;
        paymenter)
            for required in \
                configure.php \
                extensions/Others/AetherPanel/AetherPanel.php \
                extensions/Servers/AetherPanelServer/AetherPanelServer.php \
                extensions/Gateways/ManualCryptoUPI/ManualCryptoUPI.php; do
                [[ -s "$source_dir/$required" ]] || {
                    log_error "Paymenter ZIP is missing required file: $required"
                    return 1
                }
            done
            ;;
        *)
            log_error "Unsupported archive installer: $name"
            return 1
            ;;
    esac

    printf 'Downloading %s installation script...\n' "$name"
    if ! curl -fsSL "$installer_url" -o "$installer"; then
        log_error "Could not download $name installation script from $installer_url"
        return 1
    fi
    [[ -s "$installer" ]] || {
        log_error "$name installation script is empty."
        return 1
    }

    chmod 700 "$installer"
    log_ok "$name archive and installer are ready."
    printf "\nStarting %s installation...\n\n" "$name"

    case "$name" in
        homepage)
            HOMEPAGE_SOURCE_DIR="$source_dir" \
            HOMEPAGE_INSTALL_DIR="$homepage_dir" \
            PANEL_INSTALL_DIR="$panel_dir" \
            GIT_TERMINAL_PROMPT=0 bash "$installer"
            ;;
        paymenter)
            BILLING_SOURCE_DIR="$source_dir" \
            HOMEPAGE_INSTALL_DIR="$homepage_dir" \
            PANEL_INSTALL_DIR="$panel_dir" \
            GIT_TERMINAL_PROMPT=0 bash "$installer"
            ;;
    esac
}

run_billing_installer() {
    local panel_dir homepage_dir answer

    if [[ "$EUID" -ne 0 ]]; then
        log_error "Paymenter installation requires root. Re-run the installer with: sudo bash install.sh"
        return 1
    fi

    panel_dir="${PANEL_INSTALL_DIR:-/var/www/panel}"
    homepage_dir="${HOMEPAGE_INSTALL_DIR:-/var/www/aethercloud-homepage}"
    if [[ -r /dev/tty && -w /dev/tty ]]; then
        printf "AetherPanel install path [%s]: " "$panel_dir" >/dev/tty
        IFS= read -r answer </dev/tty || answer=""
        panel_dir="${answer:-$panel_dir}"

        printf "Homepage install path (if installed) [%s]: " "$homepage_dir" >/dev/tty
        IFS= read -r answer </dev/tty || answer=""
        homepage_dir="${answer:-$homepage_dir}"
    fi

    run_archive_installer "paymenter" "$PAYMENTER_ARCHIVE_URL" "$PAYMENTER_INSTALLER_URL" "$panel_dir" "$homepage_dir"
}

run_homepage_installer() {
    local panel_dir homepage_dir answer

    if [[ "$EUID" -ne 0 ]]; then
        log_error "Homepage installation requires root. Re-run the installer with: sudo bash install.sh"
        return 1
    fi
    panel_dir="${PANEL_INSTALL_DIR:-/var/www/panel}"
    homepage_dir="${HOMEPAGE_INSTALL_DIR:-/var/www/aethercloud-homepage}"
    if [[ -r /dev/tty && -w /dev/tty ]]; then
        printf "AetherPanel install path [%s]: " "$panel_dir" >/dev/tty
        IFS= read -r answer </dev/tty || answer=""
        panel_dir="${answer:-$panel_dir}"

        printf "Homepage install path [%s]: " "$homepage_dir" >/dev/tty
        IFS= read -r answer </dev/tty || answer=""
        homepage_dir="${answer:-$homepage_dir}"
    fi

    run_archive_installer "homepage" "$HOMEPAGE_ARCHIVE_URL" "$HOMEPAGE_INSTALLER_URL" "$panel_dir" "$homepage_dir"
}

show_menu() {
    local inner_width=48

    print_box_line() {
        local text="$1"
        local length=${#text}
        local left=2
        local right=$((inner_width - left - length - 2))

        (( right < 0 )) && right=0
        printf "\033[38;2;100;220;255m║\033[0m"
        printf "%*s" "$left" ""
        gradient_text "$text"
        printf "%*s" "$right" ""
        printf "  \033[38;2;100;220;255m║\033[0m\n"
    }

    print_box_border() {
        local left="$1"
        local fill="$2"
        local right="$3"
        local i
        printf "\033[38;2;80;180;255m%s" "$left"
        for ((i = 0; i < inner_width; i++)); do
            printf "%s" "$fill"
        done
        printf "%s\033[0m\n" "$right"
    }

    clear 2>/dev/null || true
    print_ascii_banner
    printf "\n"
    print_box_border "╔" "═" "╗"
    print_box_line "MAIN MENU"
    print_box_border "╠" "═" "╣"
    print_box_line "1. Install AetherPanel"
    print_box_line "2. Install Nodes"
    print_box_line "3. Install Homepage"
    print_box_line "4. Install Billing (Paymenter)"
    print_box_line "0. Exit"
    print_box_border "╚" "═" "╝"
    printf "\n"
}

ensure_curl
TMP_DIR="$(mktemp -d -t apanel-install.XXXXXX)"

clear 2>/dev/null || true
print_ascii_banner
loading_animation

while true; do
    show_menu
    printf "\033[38;2;100;220;255m➜\033[0m "
    gradient_text "Select an option"
    read -r -p ": " choice

    case "$choice" in
        1)
            run_installer "panel" "$PANEL_INSTALLER_URL"
            printf "\nPress Enter to return to the menu..."
            read -r
            ;;
        2)
            run_installer "daemon" "$DAEMON_INSTALLER_URL"
            printf "\nPress Enter to return to the menu..."
            read -r
            ;;
        3)
            if run_homepage_installer; then
                log_ok "Homepage installer finished."
            else
                log_error "Homepage installation did not complete. Fix the issue above and select option 3 to retry."
            fi
            printf "\nPress Enter to return to the menu..."
            read -r
            ;;
        4)
            if run_billing_installer; then
                log_ok "Billing installer finished."
            else
                log_error "Billing installation did not complete. Fix the issue above and select option 4 to retry."
            fi
            printf "\nPress Enter to return to the menu..."
            read -r
            ;;
        0)
            printf "Goodbye.\n"
            exit 0
            ;;
        *)
            log_error "Invalid option."
            sleep 1
            ;;
    esac
done
