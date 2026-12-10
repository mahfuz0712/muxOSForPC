#include "ProcessLauncher.h"

#include <QProcess>
#include <QStandardPaths>

namespace Mux {

QString ProcessLauncher::s_display;

ProcessLauncher::ProcessLauncher(QObject *parent)
    : QObject(parent)
{
}

void ProcessLauncher::setWaylandDisplay(const QString &name)
{
    if (s_display == name)
        return;
    s_display = name;
    emit waylandDisplayChanged();
}

QStringList ProcessLauncher::splitExec(const QString &exec)
{
    QString cleaned;
    cleaned.reserve(exec.size());
    for (int i = 0; i < exec.size(); ++i) {
        const QChar c = exec.at(i);
        if (c == QLatin1Char('%') && i + 1 < exec.size()) {
            const QChar n = exec.at(i + 1);
            ++i;
            if (n == QLatin1Char('%'))
                cleaned += QLatin1Char('%');
            // all other field codes (%f %F %u %U %i %c %k ...) are dropped
            continue;
        }
        cleaned += c;
    }
    return QProcess::splitCommand(cleaned.trimmed());
}

QProcessEnvironment ProcessLauncher::appEnvironment()
{
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    if (!s_display.isEmpty()) {
        // We are the compositor: children must talk Wayland to us, not to eglfs/xcb.
        env.insert(QStringLiteral("WAYLAND_DISPLAY"), s_display);
        env.insert(QStringLiteral("QT_QPA_PLATFORM"), QStringLiteral("wayland"));
        env.insert(QStringLiteral("XDG_SESSION_TYPE"), QStringLiteral("wayland"));
        env.insert(QStringLiteral("XDG_CURRENT_DESKTOP"), QStringLiteral("MUX"));
        env.insert(QStringLiteral("GDK_BACKEND"), QStringLiteral("wayland,x11"));
        env.insert(QStringLiteral("MOZ_ENABLE_WAYLAND"), QStringLiteral("1"));
        env.insert(QStringLiteral("SDL_VIDEODRIVER"), QStringLiteral("wayland"));
        env.insert(QStringLiteral("ELECTRON_OZONE_PLATFORM_HINT"), QStringLiteral("auto"));
        env.remove(QStringLiteral("QT_QPA_EGLFS_INTEGRATION"));
        env.remove(QStringLiteral("QT_QPA_EGLFS_KMS_ATOMIC"));
    }
    return env;
}

bool ProcessLauncher::startDetached(const QString &program, const QStringList &args, const QString &workDir)
{
    QProcess p;
    p.setProgram(program);
    p.setArguments(args);
    p.setProcessEnvironment(appEnvironment());
    if (!workDir.isEmpty())
        p.setWorkingDirectory(workDir);
    return p.startDetached();
}

bool ProcessLauncher::launch(const QString &commandLine)
{
    const QStringList parts = QProcess::splitCommand(commandLine);
    if (parts.isEmpty())
        return false;
    return startDetached(parts.first(), parts.mid(1));
}

bool ProcessLauncher::launchProgram(const QString &program, const QStringList &args)
{
    return startDetached(program, args);
}

bool ProcessLauncher::launchDesktopExec(const QString &exec, bool terminal)
{
    const QStringList parts = splitExec(exec);
    if (parts.isEmpty())
        return false;
    if (terminal)
        return startDetached(QStringLiteral("mux-terminal"), QStringList{QStringLiteral("-e")} + parts);
    return startDetached(parts.first(), parts.mid(1));
}

bool ProcessLauncher::openFolder(const QString &path)
{
    return startDetached(QStringLiteral("mux-files"), {path});
}

bool ProcessLauncher::openTerminal(const QString &workDir)
{
    return startDetached(QStringLiteral("mux-terminal"), {}, workDir);
}

bool ProcessLauncher::openSettings(const QString &page)
{
    QStringList args;
    if (!page.isEmpty())
        args << QStringLiteral("--page") << page;
    return startDetached(QStringLiteral("mux-settings"), args);
}

bool ProcessLauncher::openBrowser()
{
    return startDetached(QStringLiteral("x-www-browser"), {});
}

bool ProcessLauncher::openSoftwareStore()
{
    // Native MUX store is on the roadmap; use whatever package GUI is installed.
    static const char *candidates[] = {"gnome-software", "plasma-discover", "synaptic-pkexec", "synaptic"};
    for (const char *c : candidates) {
        if (!QStandardPaths::findExecutable(QString::fromLatin1(c)).isEmpty())
            return startDetached(QString::fromLatin1(c), {});
    }
    return startDetached(QStringLiteral("mux-terminal"), {QStringLiteral("-e"), QStringLiteral("sudo"),
                                                           QStringLiteral("apt"), QStringLiteral("update")});
}

} // namespace Mux
