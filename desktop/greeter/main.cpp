// mux-greeter - login screen for greetd.
//
// greetd starts it inside a minimal Wayland compositor (cage); see
// desktop/session/greetd-config.toml. It reuses the lock screen theme API (LockSession),
// but authenticates through greetd instead of PAM.
#include "LockSession.h"
#include "Runtime.h"

int main(int argc, char **argv)
{
    Mux::LockSession::setGreeterMode(true);
    return Mux::runApp(argc, argv, QStringLiteral("mux-greeter"), "MuxGreeter", "Main");
}
