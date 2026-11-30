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
