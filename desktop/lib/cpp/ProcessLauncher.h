#pragma once

#include <QObject>
#include <QProcessEnvironment>
#include <QString>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Starts detached child processes with a Wayland-friendly environment.
/// The compositor sets waylandDisplay so that children connect to *it*.
class ProcessLauncher : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString waylandDisplay READ waylandDisplay WRITE setWaylandDisplay NOTIFY waylandDisplayChanged)

public:
    explicit ProcessLauncher(QObject *parent = nullptr);

    QString waylandDisplay() const { return s_display; }
    void setWaylandDisplay(const QString &name);

    /// "firefox --new-window %u" -> {"firefox", "--new-window"}  (desktop-entry field codes removed)
    static QStringList splitExec(const QString &exec);
    static QProcessEnvironment appEnvironment();
    static bool startDetached(const QString &program, const QStringList &args, const QString &workDir = {});

    Q_INVOKABLE bool launch(const QString &commandLine);
    Q_INVOKABLE bool launchProgram(const QString &program, const QStringList &args = {});
    Q_INVOKABLE bool launchDesktopExec(const QString &exec, bool terminal = false);
    Q_INVOKABLE bool openFolder(const QString &path);
    Q_INVOKABLE bool openTerminal(const QString &workDir = {});
    Q_INVOKABLE bool openSettings(const QString &page = {});
    Q_INVOKABLE bool openBrowser();
    Q_INVOKABLE bool openSoftwareStore();

signals:
    void waylandDisplayChanged();

private:
    static QString s_display;
};

} // namespace Mux
