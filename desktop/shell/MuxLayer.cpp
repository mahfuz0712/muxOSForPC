#include "MuxLayer.h"

#include <LayerShellQt/Window>
#include <QRegion>
#include <QWindow>

using LayerShellQt::Window;

void MuxLayer::configure(QWindow *window, const QString &role, int exclusiveZone)
{
    if (!window)
        return;
    Window *ls = Window::get(window);
    if (!ls)
        return;
    ls->setScope(QStringLiteral("mux-") + role);
    ls->setExclusiveZone(exclusiveZone);
    ls->setKeyboardInteractivity(Window::KeyboardInteractivityNone);

    if (role == QLatin1String("background")) {
        ls->setLayer(Window::LayerBackground);
        ls->setAnchors(Window::Anchors(Window::AnchorTop | Window::AnchorBottom | Window::AnchorLeft | Window::AnchorRight));
        ls->setExclusiveZone(-1);
    } else if (role == QLatin1String("panel")) {
        ls->setLayer(Window::LayerTop);
        ls->setAnchors(Window::Anchors(Window::AnchorTop | Window::AnchorLeft | Window::AnchorRight));
    } else if (role == QLatin1String("dock")) {
        ls->setLayer(Window::LayerTop);
        ls->setAnchors(Window::Anchors(Window::AnchorBottom));
        ls->setMargins(QMargins(0, 0, 0, 6));
    } else if (role == QLatin1String("tint")) {
        // Click-through full-screen colour overlay (Night Light).
        ls->setLayer(Window::LayerOverlay);
        ls->setAnchors(Window::Anchors(Window::AnchorTop | Window::AnchorBottom | Window::AnchorLeft | Window::AnchorRight));
        ls->setExclusiveZone(-1);
    } else if (role == QLatin1String("lock")) {
        // Full-screen overlay that takes the keyboard exclusively (Wayfire 0.9 has no ext-session-lock).
        ls->setLayer(Window::LayerOverlay);
        ls->setAnchors(Window::Anchors(Window::AnchorTop | Window::AnchorBottom | Window::AnchorLeft | Window::AnchorRight));
        ls->setExclusiveZone(-1);
        ls->setKeyboardInteractivity(Window::KeyboardInteractivityExclusive);
    } else { // overlay
        ls->setLayer(Window::LayerOverlay);
        ls->setAnchors(Window::Anchors(Window::AnchorTop | Window::AnchorBottom | Window::AnchorLeft | Window::AnchorRight));
        ls->setExclusiveZone(-1);
        ls->setKeyboardInteractivity(Window::KeyboardInteractivityOnDemand);
    }
}

void MuxLayer::setKeyboard(QWindow *window, bool wanted)
{
    if (Window *ls = Window::get(window))
        ls->setKeyboardInteractivity(wanted ? Window::KeyboardInteractivityOnDemand
                                            : Window::KeyboardInteractivityNone);
}

void MuxLayer::setInteractive(QWindow *window, bool on, bool exclusiveKeyboard)
{
    if (!window)
        return;
    // A 1x1 input region = effectively click-through; an empty mask = the whole surface takes input.
    window->setMask(on ? QRegion(0, 0, qMax(1, window->width()), qMax(1, window->height())) : QRegion(0, 0, 1, 1));
    if (Window *ls = Window::get(window)) {
        ls->setKeyboardInteractivity(!on ? Window::KeyboardInteractivityNone
                                         : exclusiveKeyboard ? Window::KeyboardInteractivityExclusive
                                                             : Window::KeyboardInteractivityOnDemand);
    }
}
