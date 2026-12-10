#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Power / session actions. Uses logind through systemctl/loginctl (polkit decides permission).
class SessionActions : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

public:
    explicit SessionActions(QObject *parent = nullptr);

    Q_INVOKABLE void lock();
    Q_INVOKABLE void logout();
    Q_INVOKABLE void suspend();
    Q_INVOKABLE void reboot();
    Q_INVOKABLE void poweroff();
    Q_INVOKABLE void quit();

signals:
    void lockRequested();
};

} // namespace Mux
