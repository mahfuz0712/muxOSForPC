// muxwm - the MUX desktop compositor and shell.
//
// Runs either as the session compositor on KMS (QT_QPA_PLATFORM=eglfs, see mux-session)
// or nested inside another Wayland/X11 session for development (scripts/dev-run-nested.sh).
#include "Runtime.h"

int main(int argc, char **argv)
{
    return Mux::runApp(argc, argv, QStringLiteral("muxwm"), "MuxWM", "Main");
}
