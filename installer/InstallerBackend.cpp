#include "InstallerBackend.h"

#include <QDir>
#include <QFile>
#include <QJsonArray>
#include <QJsonDocument>
#include <QRegularExpression>
#include <QTemporaryFile>

InstallerBackend::InstallerBackend(QObject *parent)
    : QObject(parent)
{
    m_proc.setProcessChannelMode(QProcess::MergedChannels);
    connect(&m_proc, &QProcess::readyRead, this, &InstallerBackend::onOutput);
    connect(&m_proc, &QProcess::stateChanged, this, [this] { emit runningChanged(); });
    connect(&m_proc, &QProcess::errorOccurred, this, [this](QProcess::ProcessError) {
        if (m_proc.state() == QProcess::NotRunning && !m_done) {
            m_done = true;
            emit finished(false, tr("Could not start the installer helper."));
        }
    });
    connect(&m_proc, &QProcess::finished, this, [this](int code, QProcess::ExitStatus) {
        if (!m_cfgPath.isEmpty()) { QFile::remove(m_cfgPath); m_cfgPath.clear(); }
        if (m_done) return;
        m_done = true;
        if (code == 0) {
            m_progress = 100;
            emit progressChanged();
            emit finished(true, tr("muxOS is installed."));
        } else {
            emit finished(false, m_lastError.isEmpty() ? tr("Installation failed (exit code %1).").arg(code) : m_lastError);
        }
    });
    refreshDisks();
}

bool InstallerBackend::uefi() const { return QDir(QStringLiteral("/sys/firmware/efi")).exists(); }

void InstallerBackend::setDryRun(bool d)
{
    if (m_dry == d) return;
    m_dry = d;
    emit dryRunChanged();
}

void InstallerBackend::refreshDisks()
{
    m_disks.clear();
    QProcess p;
    p.start(QStringLiteral("lsblk"), { "-J", "-b", "-o", "NAME,SIZE,MODEL,TYPE,RM,TRAN,FSTYPE,PARTTYPE,LABEL" });
    p.waitForFinished(5000);
    const auto doc = QJsonDocument::fromJson(p.readAllStandardOutput());
    static const QString espGuid = QStringLiteral("c12a7328-f81f-11d2-ba4b-00a0c93ec93b");
    for (const QJsonValue &v : doc.object().value("blockdevices").toArray()) {
        const QJsonObject o = v.toObject();
        if (o.value("type").toString() != "disk") continue;
        const QString name = o.value("name").toString();
        if (name.startsWith("loop") || name.startsWith("zram") || name.startsWith("sr") || name.startsWith("ram"))
            continue;
        const qint64 size = o.value("size").toVariant().toLongLong();
        QVariantMap d;
        d["path"] = "/dev/" + name;
        d["model"] = o.value("model").toString().trimmed();
        d["size"] = size;
        d["sizeText"] = QStringLiteral("%1 GB").arg(double(size) / 1e9, 0, 'f', 1);
        d["removable"] = o.value("rm").toVariant().toString() == "1" || o.value("rm").toBool();
        QVariantList parts;
        for (const QJsonValue &cv : o.value("children").toArray()) {
            const QJsonObject c = cv.toObject();
            const qint64 psz = c.value("size").toVariant().toLongLong();
            const QString fs = c.value("fstype").toString();
            QVariantMap pm;
            pm["path"] = "/dev/" + c.value("name").toString();
            pm["size"] = psz;
            pm["sizeText"] = QStringLiteral("%1 GB").arg(double(psz) / 1e9, 0, 'f', 1);
            pm["fstype"] = fs;
            pm["label"] = c.value("label").toString();
            pm["isEsp"] = c.value("parttype").toString().toLower() == espGuid && fs == QLatin1String("vfat");
            pm["isNtfs"] = fs == QLatin1String("ntfs");
            pm["bitlocker"] = fs.contains(QLatin1String("BitLocker"), Qt::CaseInsensitive);
            parts << pm;
        }
        d["partitions"] = parts;
        m_disks << d;
    }
    emit disksChanged();
}

QStringList InstallerBackend::timezones() const
{
    QProcess p;
    p.start(QStringLiteral("timedatectl"), { "list-timezones" });
    p.waitForFinished(5000);
    QStringList l = QString::fromUtf8(p.readAllStandardOutput()).split('\n', Qt::SkipEmptyParts);
    if (l.isEmpty()) l << QStringLiteral("UTC");
    return l;
}

QVariantMap InstallerBackend::probeWindows(const QString &partition)
{
    QVariantMap r;
    QProcess p;
    p.setProcessChannelMode(QProcess::MergedChannels);
    if (m_dry) {
        r["ok"] = true; r["minBytes"] = qint64(30) * 1000 * 1000 * 1000;
        return r;
    }
    p.start(QStringLiteral("pkexec"), { "/usr/bin/mux-install-helper", "--probe-min", partition });
    if (!p.waitForFinished(120000)) { p.kill(); r["ok"] = false; r["error"] = tr("Timed out while reading the Windows partition."); return r; }
    const QString out = QString::fromUtf8(p.readAllStandardOutput());
    for (const QString &line : out.split('\n')) {
        if (line.startsWith(QLatin1String("MINBYTES "))) { r["ok"] = true; r["minBytes"] = line.mid(9).trimmed().toLongLong(); return r; }
        if (line.startsWith(QLatin1String("ERROR "))) { r["ok"] = false; r["error"] = line.mid(6); return r; }
    }
    r["ok"] = false; r["error"] = tr("Could not read the Windows partition.");
    return r;
}

QString InstallerBackend::validateAccount(const QString &user, const QString &host, const QString &pw, const QString &pw2) const
{
    static const QRegularExpression userRe(QStringLiteral("^[a-z_][a-z0-9_-]{0,31}$"));
    static const QRegularExpression hostRe(QStringLiteral("^[A-Za-z0-9][A-Za-z0-9-]{0,62}$"));
    if (!userRe.match(user).hasMatch())
        return tr("User name: lowercase letters, digits, '-' and '_' only; must start with a letter.");
    if (!hostRe.match(host).hasMatch())
        return tr("Computer name: letters, digits and '-' only.");
    if (pw.size() < 4)
        return tr("Password is too short.");
    if (pw != pw2)
        return tr("Passwords do not match.");
    return {};
}

void InstallerBackend::install(const QVariantMap &config)
{
    if (running()) return;
    QJsonObject o = QJsonObject::fromVariantMap(config);
    if (o.value("mode").toString() != QLatin1String("alongside"))
        o["confirmErase"] = o.value("disk"); // the UI has already asked for explicit confirmation

    QTemporaryFile f(QDir::tempPath() + "/mux-install-XXXXXX.json");
    f.setAutoRemove(false);
    if (!f.open()) {
        emit finished(false, tr("Cannot write the installation config."));
        return;
    }
    f.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner); // contains the password
    f.write(QJsonDocument(o).toJson());
    m_cfgPath = f.fileName();
    f.close();

    m_progress = 0;
    m_status = tr("Starting…");
    m_lastError.clear();
    m_done = false;
    emit progressChanged();

    QStringList args;
    QString prog = QStringLiteral("pkexec");
    if (m_dry) {
        prog = QStringLiteral("mux-install-helper"); // dry-run needs no privileges
        args << "--dry-run";
    } else {
        args << "/usr/bin/mux-install-helper";
    }
    args << "--config" << m_cfgPath;
    m_proc.start(prog, args);
}

void InstallerBackend::onOutput()
{
    m_buf += m_proc.readAll();
    int nl;
    while ((nl = m_buf.indexOf('\n')) >= 0) {
        const QString line = QString::fromUtf8(m_buf.left(nl)).trimmed();
        m_buf.remove(0, nl + 1);
        if (line.startsWith(QLatin1String("PROGRESS "))) {
            const QStringList parts = line.mid(9).split(' ');
            m_progress = parts.value(0).toInt();
            m_status = parts.mid(1).join(' ');
            emit progressChanged();
        } else if (line.startsWith(QLatin1String("ERROR "))) {
            m_lastError = line.mid(6);
        }
    }
}

void InstallerBackend::reboot()
{
    QProcess::startDetached(QStringLiteral("systemctl"), { "reboot" });
}
