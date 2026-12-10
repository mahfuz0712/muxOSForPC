#include "SessionActions.h"

#include <QCoreApplication>
#include <QProcess>

namespace Mux {

SessionActions::SessionActions(QObject *parent)
    : QObject(parent)
{
}

void SessionActions::lock() { emit lockRequested(); }

void SessionActions::logout()
{
    const QString sid = qEnvironmentVariable("XDG_SESSION_ID");
    if (!sid.isEmpty() && qEnvironmentVariableIsEmpty("MUX_NESTED"))
        QProcess::startDetached(QStringLiteral("loginctl"), {QStringLiteral("terminate-session"), sid});
    quit();
}

void SessionActions::suspend()
{
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("suspend")});
}

void SessionActions::reboot()
{
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("reboot")});
}

void SessionActions::poweroff()
{
    QProcess::startDetached(QStringLiteral("systemctl"), {QStringLiteral("poweroff")});
}

void SessionActions::quit() { QCoreApplication::quit(); }

} // namespace Mux
