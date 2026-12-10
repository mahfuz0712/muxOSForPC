#include "SystemStatus.h"

#include <QDir>
#include <QFile>
#include <QProcess>
#include <QRegularExpression>

namespace Mux {

static QString readSysfs(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
        return {};
    return QString::fromUtf8(f.readAll()).trimmed();
}

SystemStatus::SystemStatus(QObject *parent)
    : QObject(parent)
{
    m_timer.setInterval(5000);
    connect(&m_timer, &QTimer::timeout, this, &SystemStatus::refresh);
    m_timer.start();
    refresh();
}

void SystemStatus::refresh()
{
    readPower();
    readNetwork();
    readVolume();
    emit changed();
}

void SystemStatus::readPower()
{
    m_batteryPercent = -1;
    m_charging = false;
    const QDir ps(QStringLiteral("/sys/class/power_supply"));
    const auto entries = ps.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &e : entries) {
        const QString base = ps.filePath(e);
        if (readSysfs(base + QStringLiteral("/type")) != QStringLiteral("Battery"))
            continue;
        bool ok = false;
        const int cap = readSysfs(base + QStringLiteral("/capacity")).toInt(&ok);
        if (!ok)
            continue;
        m_batteryPercent = cap;
        const QString st = readSysfs(base + QStringLiteral("/status"));
        m_charging = (st == QStringLiteral("Charging") || st == QStringLiteral("Full"));
        break;
    }
}

void SystemStatus::readNetwork()
{
    m_networkUp = false;
    m_wifi = false;
    const QDir net(QStringLiteral("/sys/class/net"));
    const auto entries = net.entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &e : entries) {
        if (e == QLatin1String("lo"))
            continue;
        const QString base = net.filePath(e);
        if (readSysfs(base + QStringLiteral("/operstate")) != QStringLiteral("up"))
            continue;
        m_networkUp = true;
        if (QDir(base + QStringLiteral("/wireless")).exists())
            m_wifi = true;
    }
}

void SystemStatus::readVolume()
{
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [this, p](int code, QProcess::ExitStatus) {
        if (code == 0) {
            const QString out = QString::fromUtf8(p->readAllStandardOutput());
            static const QRegularExpression re(QStringLiteral("Volume:\\s*([0-9.]+)"));
            const auto m = re.match(out);
            if (m.hasMatch()) {
                const int v = qRound(m.captured(1).toDouble() * 100.0);
                const bool mu = out.contains(QStringLiteral("[MUTED]"));
                if (v != m_volume || mu != m_muted) {
                    m_volume = v;
                    m_muted = mu;
                    emit changed();
                }
            }
        }
        p->deleteLater();
    });
    connect(p, &QProcess::errorOccurred, p, &QObject::deleteLater);
    p->start(QStringLiteral("wpctl"), {QStringLiteral("get-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@")});
}

void SystemStatus::setVolume(int percent)
{
    percent = qBound(0, percent, 150);
    QProcess::startDetached(QStringLiteral("wpctl"),
                            {QStringLiteral("set-volume"), QStringLiteral("@DEFAULT_AUDIO_SINK@"),
                             QString::number(percent) + QLatin1Char('%')});
    m_volume = percent;
    emit changed();
}

void SystemStatus::toggleMute()
{
    QProcess::startDetached(QStringLiteral("wpctl"),
                            {QStringLiteral("set-mute"), QStringLiteral("@DEFAULT_AUDIO_SINK@"), QStringLiteral("toggle")});
    m_muted = !m_muted;
    emit changed();
}

} // namespace Mux
