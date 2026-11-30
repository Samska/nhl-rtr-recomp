/*
 * NHL Rock the Rink: 16:9 widescreen test plugin.
 * Widescreen is mod-owned on PSX (main.cpp clamps settings.toml aspect to 4:3),
 * so the view is selected here on activation. Culling sites are not handled yet:
 * objects may pop near the side edges.
 */
#include "mod_plugins.h"

static void nhl_widescreen_activate(void) {
    (void)psx_mod_set_fixed_display_aspect(16, 9);
}

PSX_MOD_CONSTRUCTOR(nhl_register_widescreen_plugin) {
    (void)psx_mod_register_activation_plugin("nhl.widescreen",
                                             nhl_widescreen_activate);
}
