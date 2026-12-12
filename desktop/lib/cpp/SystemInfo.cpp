#include <QStandardPaths>
#include "SystemInfo.h"

#include <QFile>
#include <QFileInfo>
#include <QHash>
#include <QSysInfo>

#include <unistd.h>
#include <pwd.h>

namespace Mux {

static QHash<QString, QString> readKeyValues(const QString &path)
{
    QHash<QString, QString> map;
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
        return map;
    const QStringList lines = QString::fromUtf8(f.readAll()).split(QLatin1Char('\n'));
    for (const QString &line : lines) {
        const int eq = line.indexOf(QLatin1Char('='));
        if (eq <= 0 || line.startsWith(QLatin1Char('#')))
            continue;
        QString v = line.mid(eq + 1).trimmed();
        if (v.size() >= 2 && v.startsWith(QLatin1Char('"')) && v.endsWith(QLatin1Char('"')))
            v = v.mid(1, v.size() - 2);
        map.insert(line.left(eq).trimmed(), v);
    }
    return map;
}

SystemInfo::SystemInfo(QObject *parent)
    : QObject(parent)
{
    const auto os = readKeyValues(QStringLiteral("/etc/os-release"));
    m_osName = os.value(QStringLiteral("PRETTY_NAME"), QStringLiteral("muxOS"));
    m_base = os.value(QStringLiteral("MUXOS_BASE"), QStringLiteral("Debian GNU/Linux"));

    QFile cpu(QStringLiteral("/proc/cpuinfo"));
    if (cpu.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList lines = QString::fromUtf8(cpu.readAll()).split(QLatin1Char('\n'));
        for (const QString &l : lines) {
            if (l.startsWith(QStringLiteral("model name"))) {
                m_cpu = l.mid(l.indexOf(QLatin1Char(':')) + 1).trimmed();
                break;
            }
        }
    }

    QFile mem(QStringLiteral("/proc/meminfo"));
    if (mem.open(QIODevice::ReadOnly | QIODevice::Text)) {
        const QStringList lines = QString::fromUtf8(mem.readAll()).split(QLatin1Char('\n'));
        for (const QString &l : lines) {
            if (l.startsWith(QStringLiteral("MemTotal:"))) {
                const qint64 kb = l.mid(9).trimmed().split(QLatin1Char(' ')).value(0).toLongLong();
                m_memory = QStringLiteral("%1 GiB").arg(kb / 1024.0 / 1024.0, 0, 'f', 1);
                break;
            }
        }
    }
}

QString SystemInfo::kernel() const { return QSysInfo::kernelVersion(); }
QString SystemInfo::hostname() const { return QSysInfo::machineHostName(); }
QString SystemInfo::architecture() const { return QSysInfo::currentCpuArchitecture(); }

QString SystemInfo::userName() const
{
    if (const passwd *pw = getpwuid(getuid()))
        return QString::fromLocal8Bit(pw->pw_name);
    return qEnvironmentVariable("USER");
}

bool SystemInfo::liveSession() const { return QFileInfo::exists(QStringLiteral("/run/live/medium")); }

} // namespace Mux

bool Mux::SystemInfo::hasProgram(const QString &program) const
{
    return !QStandardPaths::findExecutable(program).isEmpty();
}
