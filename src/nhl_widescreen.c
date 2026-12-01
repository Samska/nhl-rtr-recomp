/*
 * NHL Rock the Rink: 16:9 widescreen test plugin.
 * Widescreen is mod-owned on PSX (main.cpp clamps settings.toml aspect to 4:3),
 * so the view is selected here on activation. Culling sites are not handled yet:
 * objects may pop near the side edges.
 */
#include "mod_plugins.h"

#include <string.h>

static void nhl_widescreen_activate(void) {
    (void)psx_mod_set_fixed_display_aspect(16, 9);
}

PSX_MOD_CONSTRUCTOR(nhl_register_widescreen_plugin) {
    (void)psx_mod_register_activation_plugin("nhl.widescreen",
                                             nhl_widescreen_activate);
}

/* Blurred side bars: menus, FMVs and other 4:3 screens get a blurred, darkened
 * copy of the image in the bars instead of black (runtime: gpu_gl_renderer.c). */
extern void gl_renderer_set_blur_fill(int on);

static void nhl_blur_sides_activate(void) {
    gl_renderer_set_blur_fill(1);
}

PSX_MOD_CONSTRUCTOR(nhl_register_blur_sides_plugin) {
    (void)psx_mod_register_activation_plugin("nhl.blur-sides",
                                             nhl_blur_sides_activate);
}

/* In-game menu (F10): a single-disc title gets the runtime's minimal fallback
 * menu by default (fullscreen, window size, volume). Choosing recomp-ui's menu
 * as the title's provider adds renderer/look rows and "Return to launcher",
 * which is where the Display, PGXP, Controls and Mods pages live. */
#include "psx_menu_host.h"
extern const PsxMenuProvider *recomp_ui_psx_menu_provider(void);

PSX_MOD_CONSTRUCTOR(nhl_select_menu_provider) {
    (void)psx_menu_set_provider(recomp_ui_psx_menu_provider());
}

/* Shared progress (NHL Challenge). The profile's team table in main RAM holds
 * one 16-byte record per team: +0 status (0 locked, 1 unlocked, 3 beaten),
 * +1..+3 skate / gear / stick upgrades (see upgrade_byte_ok), then the tournament results and championship unlocks.
 * Everything after +0 is kept per team by the game, so a new team starts the
 * championship from zero. This plugin keeps bytes +1..+15 identical on every
 * team: the first time a profile is seen it takes the most advanced team's
 * record, and afterwards any change on one team (a game or tournament won, an
 * upgrade won or staked and lost, a championship unlocked) is copied to all of
 * them. The game saves the table as it is, so progress shared while the mod is
 * on stays on every team. */
#define NHL_PROFILE_NAME 0x80091338u
#define NHL_TEAM_TABLE   0x800913b8u
#define NHL_TEAM_COUNT   42
#define NHL_TEAM_STRIDE  16u
#define NHL_SHARED_FIRST 1
#define NHL_SHARED_BYTES 15

static int s_shared_valid = 0;
static uint8_t s_shared[NHL_SHARED_BYTES];
static uint32_t s_shared_profile = 0;

/* An upgrade byte holds the equipped level (high nibble, 0..3) and a mask of
 * the levels owned (low nibble: 0x11 = level 1, 0x23 = level 2 with levels 1
 * and 2 owned); the all-star teams hold 0x0f. */
static int upgrade_byte_ok(uint8_t v) {
    return v == 0x0f || ((v >> 4) <= 3 && (v & 15) <= 7);
}

static uint32_t profile_name_hash(void) {
    uint32_t h = 2166136261u;
    for (uint32_t i = 0; i < 12; ++i) {
        const uint8_t c = psx_mod_read_byte(NHL_PROFILE_NAME + i);
        if (!c) break;
        if (c < 0x20 || c > 0x7e) return 0;
        h = (h ^ c) * 16777619u;
    }
    return h == 2166136261u ? 0 : h;
}

/* How far a team got: championship unlocks first, then tournament results,
 * then upgrade levels. */
static unsigned progress_score(const uint8_t* r) {
    unsigned unlocks = 0, results = 0, items = 0;
    for (int k = 8; k < 16; ++k) unlocks += (r[k] & 15) + (r[k] >> 4);
    for (int k = 4; k < 8; ++k) results += (r[k] & 15) + (r[k] >> 4);
    for (int k = 1; k < 4; ++k) items += r[k] >> 4;
    return unlocks * 4096u + results * 64u + items;
}

static void nhl_shared_upgrades_vblank(void) {
    uint8_t rec[NHL_TEAM_COUNT][NHL_TEAM_STRIDE];
    int shared_team[NHL_TEAM_COUNT];
    const uint32_t profile = profile_name_hash();
    if (!profile) { s_shared_valid = 0; return; }
    /* Only act on a table that looks like the profile's: anything else (a
     * profile being loaded or cleared) is left alone. */
    for (int t = 0; t < NHL_TEAM_COUNT; ++t) {
        for (unsigned k = 0; k < NHL_TEAM_STRIDE; ++k)
            rec[t][k] = psx_mod_read_byte(NHL_TEAM_TABLE + t * NHL_TEAM_STRIDE + k);
        if (rec[t][0] > 3) { s_shared_valid = 0; return; }
        for (int k = 1; k < 4; ++k)
            if (!upgrade_byte_ok(rec[t][k])) { s_shared_valid = 0; return; }
        shared_team[t] = rec[t][1] != 0x0f;   /* all-star records stay as they are */
    }
    if (!s_shared_valid || profile != s_shared_profile) {
        int best = -1;
        for (int t = 0; t < NHL_TEAM_COUNT; ++t)
            if (shared_team[t] && (best < 0 ||
                progress_score(rec[t]) > progress_score(rec[best]))) best = t;
        if (best < 0) return;
        memcpy(s_shared, rec[best] + NHL_SHARED_FIRST, NHL_SHARED_BYTES);
        s_shared_valid = 1;
        s_shared_profile = profile;
    } else {
        /* The team in play is the one whose record changed: adopt its record. */
        for (int t = 0; t < NHL_TEAM_COUNT; ++t)
            if (shared_team[t] &&
                memcmp(rec[t] + NHL_SHARED_FIRST, s_shared, NHL_SHARED_BYTES) != 0) {
                memcpy(s_shared, rec[t] + NHL_SHARED_FIRST, NHL_SHARED_BYTES);
                break;
            }
    }
    for (int t = 0; t < NHL_TEAM_COUNT; ++t) {
        if (!shared_team[t]) continue;
        for (int k = 0; k < NHL_SHARED_BYTES; ++k)
            if (rec[t][NHL_SHARED_FIRST + k] != s_shared[k])
                psx_mod_write_byte(NHL_TEAM_TABLE + t * NHL_TEAM_STRIDE + NHL_SHARED_FIRST + k,
                                   s_shared[k]);
    }
}

static void nhl_shared_upgrades_reset(void) { s_shared_valid = 0; }

PSX_MOD_CONSTRUCTOR(nhl_register_shared_upgrades_plugin) {
    (void)psx_mod_register_vblank_plugin("nhl.shared-upgrades", nhl_shared_upgrades_vblank);
    (void)psx_mod_register_session_reset_plugin("nhl.shared-upgrades", nhl_shared_upgrades_reset);
}
