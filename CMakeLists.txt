cmake_minimum_required(VERSION 3.20)
set(PSXRECOMP_ROOT "${CMAKE_CURRENT_SOURCE_DIR}/psxrecomp" CACHE PATH
    "Path to psxrecomp")
if(NOT EXISTS "${PSXRECOMP_ROOT}/runtime/runtime.cmake")
    message(FATAL_ERROR
        "PSXRecomp runtime is missing: ${PSXRECOMP_ROOT}/runtime/runtime.cmake\n"
        "This project expects the psxrecomp framework checkout at ${PSXRECOMP_ROOT}.\n"
        "Run: git submodule update --init --recursive\n"
        "If psxrecomp/ is not a submodule, set -DPSXRECOMP_ROOT=<path-to-psxrecomp>.")
endif()

project(NHLRockTheRinkRecomp LANGUAGES C CXX)

# --- Opt-in product surfaces (OFF by default in the framework) -------------
# Scaffold prompts / flags fill these. Without recomp-ui, PSX_RECOMP_UI is OFF.
# The wizard (WIZARD_CMAKE_BLOCK / ENABLE_SETUP_WIZARD) is the first-run disc
# picker. It stays off: scripts/setup.ps1 generates the game C from the
# player's own disc before the build.
set(PSX_RECOMP_UI ON CACHE BOOL
    "recomp-ui launcher (local clone at ./recomp-ui)" FORCE)
# netplay off
# wizard off
include("${PSXRECOMP_ROOT}/runtime/runtime.cmake")

# This project's own mod catalog. The FRAMEWORK stages it -- together with its
# builtin psx.* packages -- into <exe-dir>/mods/bundled, and refuses to
# configure if a catalog exists here but is not declared. Shared Internal
# Resolution is included even with a builtin allowlist, enabled at 4x on fresh
# profiles, with 1x..32x choices; do not supply a title-local copy of that id.
# Never copy the catalog by hand: five titles did, and framework 4cc04be3's rename of the staged
# directory broke all five silently (bead beads-eio.3.101).
set(PSX_PRELOADED_MODS "${CMAKE_CURRENT_SOURCE_DIR}/mods/preloaded")
if(NOT IS_DIRECTORY "${PSX_PRELOADED_MODS}")
    set(PSX_PRELOADED_MODS "NONE")
endif()

psxrecomp_add_game_runtime(psx-runtime
    PRELOADED_MODS_DIR "${PSX_PRELOADED_MODS}"
    # Framework builtins this title does not offer (not useful for NHL; the blurred
    # side bars mod replaces the bezel).
    EXCLUDE_BUILTIN_MODS
        psx.enhancement.8mb-ram
        psx.enhancement.fast-loading
        psx.integration.debug-server
        psx.presentation.bezel
    # Trusted plugin for mods/preloaded/packages/nhl.enhancement.widescreen.
    EXTRAS_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/src/nhl_widescreen.c"
    # PGXP hook flavor: settings.toml geometry_correction/perspective_texturing need it.
    PGXP
    # Disc overlays (FRONT.BIN / INGAME.BIN) compiled from your disc via aot/overlays.json.
    GAME_OVERLAY_STATIC_C "${CMAKE_CURRENT_SOURCE_DIR}/generated/overlays_static.c"
    # ENABLE_NETPLAY_IF_PRESENT
    # NETPLAY_LOBBY_URL
    # ENABLE_SETUP_WIZARD
    WINDOW_TITLE "NHL Rock the Rink Recompiled"
    DEFAULT_GAME_CONFIG_PATH "game.toml"
    MAX_PLAYERS 2
    # LAUNCHER_BOXART "${CMAKE_CURRENT_SOURCE_DIR}/launcher_assets/img/boxart.tga"
    APP_ICON "${PSXRECOMP_ROOT}/assets/psxrecomp.ico"
    # Game C is generated locally from your own disc by scripts/setup.ps1
    # (psxrecomp_cli.py generate). It is never committed.
    GEN_MARKER "generated/SLUS_010.85_dispatch.c"
    GEN_FULL_GLOB "generated/SLUS_010.85_full_*.c"
    CODEGEN_SETUP_SOURCES "${CMAKE_CURRENT_SOURCE_DIR}/codegen_setup.c"
)

# Stage runtime configs next to the exe for direct build/ launches. Only copy
# files that exist â€” never fail POST_BUILD when game_options.toml is absent.
foreach(_PSX_RUNTIME_CONFIG game.toml game_options.toml)
    if(EXISTS "${CMAKE_CURRENT_SOURCE_DIR}/${_PSX_RUNTIME_CONFIG}")
        add_custom_command(TARGET psx-runtime POST_BUILD
            COMMAND ${CMAKE_COMMAND} -E copy_if_different
                "${CMAKE_CURRENT_SOURCE_DIR}/${_PSX_RUNTIME_CONFIG}"
                "$<TARGET_FILE_DIR:psx-runtime>/${_PSX_RUNTIME_CONFIG}"
            COMMENT "Staging ${_PSX_RUNTIME_CONFIG}"
            VERBATIM)
    endif()
endforeach()

# recomp-ui launcher_imgui.cpp assumes C++17 path::u8string() (std::string); the
# runtime target builds C++20, where it returns std::u8string. Local fix only.
set_source_files_properties(
    "${CMAKE_CURRENT_SOURCE_DIR}/recomp-ui/src/common/backends/imgui/launcher_imgui.cpp"
    PROPERTIES COMPILE_OPTIONS "-fno-char8_t")
