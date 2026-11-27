#!/bin/sh
# ==============================================================================
# SCRIPT      : install.sh
# RÉVISION    : Rev 1.1 (System & User Interactive Help Deployment)
# PROJET      : RAP-EDIT / RAPTOR DEFENSE COMPANION
# BLOC DESCRIPTIF DES NOUVELLES INTÉGRATIONS :
#   - Ajout de HELP_URL et TARGET_DOC (/usr/local/share/doc/rap-edit en mode
#     root, ${HOME}/.local/share/doc/rap-edit en mode utilisateur) en cohérence
#     avec la résolution multi-chemins de rap_edit_ui.c (Rev 4.7).
#   - Ajout de l'étape [3/3] dans fetch_and_install() avec drapeau curl -fsSL
#     afin d'interrompre l'installation si un fichier distant est absent.
#   - Remplacement de echo -e par printf pour une compatibilité POSIX stricte
#     avec /bin/sh (dash) sous Debian 13.
# FONCTIONS NUMÉROTÉES :
#   1. check_architecture (Vérification de la compatibilité matérielle x86_64)
#   2. check_privileges (Détermination des répertoires bin, man et doc selon les droits)
#   3. fetch_and_install (Téléchargement synchrone du binaire, du manuel et de l'aide TUI)
#   4. verify_installation (Validation de l'intégrité des fichiers déployés)
# ==============================================================================

set -e

# Palette de couleurs ANSI
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
BOLD='\033[1m'
RESET='\033[0m'

BASE_URL="https://raptor.binokub.com/rap-editor"
BIN_URL="${BASE_URL}/bin/rap-edit"
MAN_URL="${BASE_URL}/rap-edit.1"
HELP_URL="${BASE_URL}/rap_help.txt"

# 1. Vérification de l'architecture matérielle
check_architecture() {
    ARCH=$(uname -m)
    if [ "$ARCH" != "x86_64" ]; then
        printf "%b[!] Erreur : Le binaire statique RAP-EDIT est forgé pour x86_64 (architecture actuelle : %s).%b\n" "${RED}" "${ARCH}" "${RESET}"
        exit 1
    fi
}

# 2. Détermination des répertoires cibles selon les privilèges
check_privileges() {
    if [ "$(id -u)" -eq 0 ]; then
        TARGET_BIN="/usr/local/bin"
        TARGET_MAN="/usr/local/share/man/man1"
        TARGET_DOC="/usr/local/share/doc/rap-edit"
    else
        TARGET_BIN="${HOME}/.local/bin"
        TARGET_MAN="${HOME}/.local/share/man/man1"
        TARGET_DOC="${HOME}/.local/share/doc/rap-edit"
        printf "%b[i] Installation sans droits root : cible vers %s%b\n" "${YELLOW}" "${TARGET_BIN}" "${RESET}"
    fi
    mkdir -p "${TARGET_BIN}" "${TARGET_MAN}" "${TARGET_DOC}"
}

# 3. Rapatriement et pose physique des composants
fetch_and_install() {
    printf "%b%b>>> DÉPLOIEMENT RAP-EDIT (RAPTOR DEFENSE) <<<%b\n" "${CYAN}" "${BOLD}" "${RESET}"

    printf "[1/3] Téléchargement du binaire statique ELF 64-bit... "
    curl -fsSL "${BIN_URL}" -o "${TARGET_BIN}/rap-edit"
    chmod 755 "${TARGET_BIN}/rap-edit"
    printf "%b[OK]%b\n" "${GREEN}" "${RESET}"

    printf "[2/3] Installation de la page de manuel UNIX... "
    curl -fsSL "${MAN_URL}" -o "${TARGET_MAN}/rap-edit.1"
    chmod 644 "${TARGET_MAN}/rap-edit.1"
    printf "%b[OK]%b\n" "${GREEN}" "${RESET}"

    printf "[3/3] Installation du guide d'aide interactif... "
    curl -fsSL "${HELP_URL}" -o "${TARGET_DOC}/rap_help.txt"
    chmod 644 "${TARGET_DOC}/rap_help.txt"
    printf "%b[OK]%b\n" "${GREEN}" "${RESET}"
}

# 4. Contrôle d'intégrité final
verify_installation() {
    if [ -x "${TARGET_BIN}/rap-edit" ] && [ -f "${TARGET_DOC}/rap_help.txt" ]; then
        printf "\n%b%b[✓] RAP-EDIT a été installé avec succès :%b\n" "${GREEN}" "${BOLD}" "${RESET}"
        printf "    - Exécutable : %s/rap-edit\n" "${TARGET_BIN}"
        printf "    - Manuel     : %s/rap-edit.1\n" "${TARGET_MAN}"
        printf "    - Aide TUI   : %s/rap_help.txt\n" "${TARGET_DOC}"
        printf "\n%bExemples d'utilisation :%b\n" "${BOLD}" "${RESET}"
        printf "    %brap-edit <fichier1> [fichier2]%b\n" "${CYAN}" "${RESET}"
        printf "    %bman rap-edit%b\n\n" "${CYAN}" "${RESET}"
    else
        printf "%b[!] Échec critique de l'installation.%b\n" "${RED}" "${RESET}"
        exit 1
    fi
}

# Séquence d'exécution
check_architecture
check_privileges
fetch_and_install
verify_installation
