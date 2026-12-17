// MuxLayer - tiny QML-callable helper that turns a QQuickWindow into a wlr-layer-shell surface
// (via Debian's layer-shell-qt). Must be called before the window is shown.
#pragma once
#include <QObject>
#include <QQmlEngine>
#include <QString>
#include <QWindow>



class MuxLayer : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
public:
    explicit MuxLayer(QObject *parent = nullptr) : QObject(parent) {}

    // role: "background" | "panel" | "dock" | "overlay"
    Q_INVOKABLE void configure(QWindow *window, const QString &role, int exclusiveZone = 0);
    Q_INVOKABLE void setKeyboard(QWindow *window, bool wanted);
    // Always-mapped overlay surfaces: off = click-through + no keyboard, on = normal input.
    Q_INVOKABLE void setInteractive(QWindow *window, bool on, bool exclusiveKeyboard = false);
};
