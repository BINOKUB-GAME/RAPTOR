# ==============================================================================
# NOM DU SCRIPT   : CMakeLists.txt
# RÉVISION        : Rev 1.16 (2026-12-05)
# PROJET          : RAPTOR v2.0 (Système d'Audit Défensif & Traque Mémoire)
# RESPONSABILITÉ  : Configuration générale du système de construction CMake.
#                   - Cible C99 avec extensions GNU (Linux/POSIX) et standard Windows.
#                   - Profil de build Release (-O3).
#                   - Intégration autonome de Raylib via FetchContent en mode SYSTEM.
#                   - Assemblage de l'exécutable unifié 'raptor' (GUI).
#                   - Assemblage du binaire d'urgence 'rap' (CLI) et 'rapless'.
#                   - Intégration modulaire des greffons de remédiation réseau.
#                   - Déploiement système complet des binaires et des ressources
#                     (assets/rules, fonts, icons, logo) dans le préfixe cible.
#                   - Génération automatisée du paquet Debian (.deb) via CPack.
#
# BLOC DESCRIPTIF DES NOUVELLES INTÉGRATIONS (Rev 1.16) :
#   - Ajout de la Section 9 (CPack) pour produire le paquet raptor_2.0.0_amd64.deb
#     compatible Debian 12/13 (Trixie) et Linux Mint (LMDE).
#   - Synchronisation de CPACK_PACKAGING_INSTALL_PREFIX avec CMAKE_INSTALL_PREFIX
#     afin que RAPTOR_SHARE_DIR pointe exactement vers /usr/share/raptor dans le .deb.
#   - Activation de CPACK_DEBIAN_PACKAGE_SHLIBDEPS pour la détection automatique
#     des dépendances partagées (libc6, libgl1, libX11) et ajout de curl/libnotify-bin.
#
# INTÉGRATIONS PRÉCÉDENTES (Rev 1.15) :
#   - Inclusion de GNUInstallDirs et exposition de RAPTOR_SHARE_DIR.
#   - Ajout de install(DIRECTORY assets ...) dans la section 8.4.
# ==============================================================================

cmake_minimum_required(VERSION 3.16...3.30)

# ------------------------------------------------------------------------------
# 1. DÉFINITION DU PROJET & STANDARDS DE COMPILATION
# ------------------------------------------------------------------------------
project(raptor
    VERSION 2.0.0
    DESCRIPTION "RAPTOR // Système d'Audit Défensif & Traque Mémoire"
    LANGUAGES C
)

if(NOT CMAKE_BUILD_TYPE AND NOT CMAKE_CONFIGURATION_TYPES)
    set(CMAKE_BUILD_TYPE "Release" CACHE STRING "Type de build sélectionné" FORCE)
endif()

set(CMAKE_C_STANDARD 99)
set(CMAKE_C_STANDARD_REQUIRED ON)
set(CMAKE_C_EXTENSIONS ON)

include(GNUInstallDirs)

# ------------------------------------------------------------------------------
# 2. RÉPERTOIRES D'INCLUSION GLOBAUX
# ------------------------------------------------------------------------------
include_directories(
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_SOURCE_DIR}/src/core
)

# ------------------------------------------------------------------------------
# 3. GESTION AUTONOME DE RAYLIB (FETCHCONTENT - MODE SILENCIEUX SYSTEM)
# ------------------------------------------------------------------------------
include(FetchContent)

set(CMAKE_WARN_DEPRECATED OFF CACHE BOOL "" FORCE)

FetchContent_Declare(
    raylib
    GIT_REPOSITORY https://github.com/raysan5/raylib.git
    GIT_TAG 5.0
    GIT_SHALLOW TRUE
    SYSTEM
)
set(BUILD_EXAMPLES OFF CACHE BOOL "" FORCE)
FetchContent_MakeAvailable(raylib)

if(TARGET raylib)
    if(MSVC)
        target_compile_options(raylib PRIVATE /w)
        if(TARGET glfw)
            target_compile_options(glfw PRIVATE /w)
        endif()
    else()
        target_compile_options(raylib PRIVATE -w)
        if(TARGET glfw)
            target_compile_options(glfw PRIVATE -w)
        endif()
    endif()
endif()

set(CMAKE_WARN_DEPRECATED ON CACHE BOOL "" FORCE)

# ------------------------------------------------------------------------------
# 4. COLLECTE DES SOURCES DU SOCLE UNIVERSEL
# ------------------------------------------------------------------------------
set(RAPTOR_CORE_SOURCES
    src/core/raptor_data.c
    src/core/raptor_registry.c
    src/core/raptor_differential.c
    src/core/mem_stealth.c
    src/core/preload_hunter.c
    src/core/raptor_notify.c
    src/core/rap_oom.c
    src/core/rap_blackbox.c
    src/core/rap_reflex.c
)

set(RAPTOR_REPORT_SOURCES
    src/report/report_cli.c
    src/report/report_html.c
    src/report/report_audit_log.c
)

set(RAPTOR_UI_SOURCES
    src/ui/ui_engine.c
    src/ui/ui_resources.c
    src/ui/ui_layout.c
    src/ui/ui_views.c
    src/ui/views/view_global.c
    src/ui/views/view_processes.c
    src/ui/views/view_network.c
    src/ui/views/view_diff.c
    src/ui/views/view_ai.c
    src/ui/modals/modal_guide.c
    src/ui/ui_tooltip.c
)

set(RAPTOR_MAIN_SOURCE
    src/main.c
)

# ------------------------------------------------------------------------------
# 5. GREFFONS (ISOLATION STRICTE SELON L'OS)
# ------------------------------------------------------------------------------
set(RAPTOR_PLUGIN_SOURCES)

if(UNIX)
    list(APPEND RAPTOR_PLUGIN_SOURCES
        src/plugins/plugin_memory_rwx.c
        src/plugins/plugin_network_sockets.c
        src/plugins/plugin_heuristics_expert.c
        src/plugins/plugin_anomaly_engine.c
        src/plugins/plugin_net_guard.c
        src/plugins/plugin_asn_intel.c
    )
    add_compile_definitions(RAPTOR_PLATFORM_LINUX=1)
elseif(WIN32)
    add_compile_definitions(RAPTOR_PLATFORM_WINDOWS=1)
endif()

# ------------------------------------------------------------------------------
# 6. DÉCLARATION DU BINAIRE EXÉCUTABLE & OPTIONS DE COMPILATION (RAPTOR GUI)
# ------------------------------------------------------------------------------
add_executable(raptor
    ${RAPTOR_MAIN_SOURCE}
    ${RAPTOR_CORE_SOURCES}
    ${RAPTOR_REPORT_SOURCES}
    ${RAPTOR_UI_SOURCES}
    ${RAPTOR_PLUGIN_SOURCES}
)

target_include_directories(raptor PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/include
    ${CMAKE_CURRENT_SOURCE_DIR}/include/raptor
    ${CMAKE_CURRENT_SOURCE_DIR}/src/ui
    ${CMAKE_CURRENT_SOURCE_DIR}/src/core
)

if(UNIX)
    target_compile_definitions(raptor PRIVATE
        _GNU_SOURCE=1
        RAPTOR_SHARE_DIR="${CMAKE_INSTALL_FULL_DATADIR}/raptor"
    )
else()
    target_compile_definitions(raptor PRIVATE
        RAPTOR_SHARE_DIR="${CMAKE_INSTALL_FULL_DATADIR}/raptor"
    )
endif()

if(MSVC)
    target_compile_options(raptor PRIVATE /W4 /utf-8)
else()
    target_compile_options(raptor PRIVATE -Wall -Wextra -Wformat=2 -Wno-unused-parameter)
endif()

# ------------------------------------------------------------------------------
# 7. LIAISON DES BIBLIOTHÈQUES (RAPTOR GRAPHIQUE)
# ------------------------------------------------------------------------------
target_link_libraries(raptor PRIVATE raylib)

if(UNIX)
    target_link_libraries(raptor PRIVATE
        m
        pthread
        dl
        rt
    )
elseif(WIN32)
    target_link_libraries(raptor PRIVATE
        winmm
        gdi32
        user32
        shell32
    )
endif()

# ------------------------------------------------------------------------------
# 8. OUTILS DE SECOURS EN LIGNE DE COMMANDE (CLI - SECTIONS 16 & 17)
# ------------------------------------------------------------------------------
if(UNIX)
    # 8.1. Téléscripteur autonome d'urgence (0 heap, zéro dépendance externe)
    add_executable(rapless
        src/cli/rapless.c
    )
    target_include_directories(rapless PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/src/cli
    )
    target_compile_definitions(rapless PRIVATE
        _GNU_SOURCE=1
        RAPTOR_SHARE_DIR="${CMAKE_INSTALL_FULL_DATADIR}/raptor"
    )
    target_compile_options(rapless PRIVATE -Wall -Wextra -Wformat=2)

    # 8.2. Génération automatique de la documentation unique (SSOT)
    add_custom_command(
        OUTPUT ${CMAKE_CURRENT_SOURCE_DIR}/src/cli/rap_man_data.h
        COMMAND python3 ${CMAKE_CURRENT_SOURCE_DIR}/tools/gen_man.py
        DEPENDS 
            ${CMAKE_CURRENT_SOURCE_DIR}/docs/man/rap.1.md 
            ${CMAKE_CURRENT_SOURCE_DIR}/docs/DICTIONNAIRE-DES-FONCTIONS-22-10-2026.md
            ${CMAKE_CURRENT_SOURCE_DIR}/tools/gen_man.py
        WORKING_DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}
        COMMENT "[SSOT] Generation automatique de rap_man_data.h et man_data.js"
        VERBATIM
    )

    add_custom_target(gen_man
        DEPENDS ${CMAKE_CURRENT_SOURCE_DIR}/src/cli/rap_man_data.h
    )

    # 8.3. Dispatcher chirurgical modulaire en ligne de commande
    set(RAP_CLI_SOURCES
        src/cli/rap_main.c
        src/cli/rap_common.c
        src/cli/cmd_status.c
        src/cli/cmd_top.c
        src/cli/cmd_hunt.c
        src/cli/cmd_rx.c
        src/cli/cmd_preload.c
        src/cli/cmd_heur.c
        src/cli/cmd_net.c
        src/cli/cmd_sentry.c
        src/cli/cmd_kill.c
        src/cli/cmd_man.c
        src/engine/sentry_engine.c
        src/core/rap_oom.c
        src/core/rap_blackbox.c
        src/core/rap_reflex.c
        src/cli/cmd_netop.c
        src/cli/netop_engine.c
        src/cli/netop_router.c
        src/cli/netop_cmd_kill.c
        src/cli/netop_cmd_ban.c
        src/cli/netop_cmd_inspect.c
        src/cli/netop_cmd_sort.c
        src/cli/netop_cmd_filter.c
    )

    add_executable(rap
        ${RAP_CLI_SOURCES}
    )

    add_dependencies(rap gen_man)

    target_include_directories(rap PRIVATE
        ${CMAKE_CURRENT_SOURCE_DIR}/include
        ${CMAKE_CURRENT_SOURCE_DIR}/src/cli
        ${CMAKE_CURRENT_SOURCE_DIR}/src/engine
        ${CMAKE_CURRENT_SOURCE_DIR}/src/core
    )
    target_compile_definitions(rap PRIVATE
        _GNU_SOURCE=1
        RAPTOR_SHARE_DIR="${CMAKE_INSTALL_FULL_DATADIR}/raptor"
    )
    target_compile_options(rap PRIVATE -Wall -Wextra -Wformat=2)

    target_link_libraries(rap PRIVATE
        m
        pthread
        dl
        rt
    )

    # 8.4. Règles d'installation standardisées
    install(TARGETS raptor rap rapless
        RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR}
        OPTIONAL
    )

    install(DIRECTORY ${CMAKE_CURRENT_SOURCE_DIR}/assets
        DESTINATION ${CMAKE_INSTALL_DATADIR}/raptor
        FILE_PERMISSIONS OWNER_READ OWNER_WRITE GROUP_READ WORLD_READ
        DIRECTORY_PERMISSIONS OWNER_READ OWNER_WRITE OWNER_EXECUTE GROUP_READ GROUP_EXECUTE WORLD_READ WORLD_EXECUTE
    )
endif()

# ------------------------------------------------------------------------------
# 9. EMPAQUETAGE SYSTÈME DEBIAN (.DEB) VIA CPACK
# ------------------------------------------------------------------------------
if(UNIX AND NOT APPLE)
    set(CPACK_GENERATOR "DEB")
    set(CPACK_PACKAGE_NAME "raptor")
    set(CPACK_PACKAGE_VERSION "${PROJECT_VERSION}")
    set(CPACK_PACKAGE_VENDOR "BINOKUB-GAME")
    set(CPACK_PACKAGE_CONTACT "BINOKUB-GAME <https://github.com/BINOKUB-GAME/RAPTOR>")
    set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "RAPTOR v2.0 // Disjoncteur Système & Traque Mémoire (CLI + GUI)")
    set(CPACK_PACKAGE_DESCRIPTION "Suite défensive d'urgence et d'investigation mémoire en C99 strict (0-heap CLI rap/rapless + station visuelle Raylib raptor).")

    set(CPACK_PACKAGING_INSTALL_PREFIX "${CMAKE_INSTALL_PREFIX}")
    set(CPACK_DEBIAN_PACKAGE_ARCHITECTURE "amd64")
    set(CPACK_PACKAGE_FILE_NAME "raptor_${PROJECT_VERSION}_amd64")
    set(CPACK_DEBIAN_PACKAGE_SECTION "admin")
    set(CPACK_DEBIAN_PACKAGE_PRIORITY "optional")
    set(CPACK_DEBIAN_PACKAGE_HOMEPAGE "https://github.com/BINOKUB-GAME/RAPTOR")
    set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)
    set(CPACK_DEBIAN_PACKAGE_DEPENDS "curl, libnotify-bin")
    set(CPACK_STRIP_FILES ON)

    include(CPack)
endif()
