// mux-shell - the MUX desktop shell as wlr-layer-shell clients (wallpaper, panel, dock, overlays).
// Runs under a wlroots compositor (Wayfire); see docs/COMPOSITOR_MIGRATION.md.
#include "Runtime.h"

int main(int argc, char **argv)
{
    return Mux::runApp(argc, argv, QStringLiteral("mux-shell"), "MuxShell", "Main");
}
