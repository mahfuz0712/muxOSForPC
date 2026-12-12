#pragma once

#include <QJsonObject>
#include <QObject>
#include <QProcess>
#include <QVariantList>

/// Bridges the installer UI to disk discovery (lsblk) and the privileged helper (via pkexec).
class InstallerBackend : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList disks READ disks NOTIFY disksChanged)
    Q_PROPERTY(int progress READ progress NOTIFY progressChanged)
    Q_PROPERTY(QString status READ status NOTIFY progressChanged)
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)
    Q_PROPERTY(bool uefi READ uefi CONSTANT)
    Q_PROPERTY(bool dryRun READ dryRun WRITE setDryRun NOTIFY dryRunChanged)

public:
    explicit InstallerBackend(QObject *parent = nullptr);

    QVariantList disks() const { return m_disks; }
    int progress() const { return m_progress; }
    QString status() const { return m_status; }
    bool running() const { return m_proc.state() != QProcess::NotRunning; }
    bool uefi() const;
    bool dryRun() const { return m_dry; }
    void setDryRun(bool d);

    Q_INVOKABLE void refreshDisks();
    /// config keys: disk, hostname, username, fullname, password, timezone, locale, keyboard
    Q_INVOKABLE void install(const QVariantMap &config);
    Q_INVOKABLE void reboot();
    /// Asks the helper (pkexec) for the smallest size the NTFS partition can shrink to. {ok, minBytes, error}
    Q_INVOKABLE QVariantMap probeWindows(const QString &partition);
    Q_INVOKABLE QStringList timezones() const;
    Q_INVOKABLE QString validateAccount(const QString &user, const QString &host, const QString &pw, const QString &pw2) const;

signals:
    void disksChanged();
    void progressChanged();
    void runningChanged();
    void dryRunChanged();
    void finished(bool ok, const QString &message);

private:
    void onOutput();

    QVariantList m_disks;
    QProcess m_proc;
    QByteArray m_buf;
    QString m_cfgPath;
    int m_progress = 0;
    QString m_status;
    QString m_lastError;
    bool m_done = false;
    bool m_dry = false;
};
