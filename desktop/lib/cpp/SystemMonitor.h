#pragma once

#include <QObject>
#include <QTimer>
#include <QVariantList>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// CPU and RAM usage for the panel meter, read from /proc/stat and /proc/meminfo every 2 seconds.
class SystemMonitor : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(int cpuPercent READ cpuPercent NOTIFY changed)
    Q_PROPERTY(int memPercent READ memPercent NOTIFY changed)
    Q_PROPERTY(int memUsedMb READ memUsedMb NOTIFY changed)
    Q_PROPERTY(int memTotalMb READ memTotalMb NOTIFY changed)
    Q_PROPERTY(QVariantList cpuHistory READ cpuHistory NOTIFY changed)
    Q_PROPERTY(QVariantList memHistory READ memHistory NOTIFY changed)

public:
    explicit SystemMonitor(QObject *parent = nullptr);
    int cpuPercent() const { return m_cpu; }
    int memPercent() const { return m_memPct; }
    int memUsedMb() const { return m_memUsed; }
    int memTotalMb() const { return m_memTotal; }
    QVariantList cpuHistory() const { return m_cpuHist; }
    QVariantList memHistory() const { return m_memHist; }

    /// Parses the first "cpu " line of /proc/stat; exposed for tests. Returns false on bad input.
    static bool parseCpuLine(const QByteArray &line, quint64 &busy, quint64 &total);
    static bool parseMeminfo(const QByteArray &text, int &usedMb, int &totalMb);

signals:
    void changed();

private:
    void sample();

    QTimer m_timer;
    quint64 m_lastBusy = 0, m_lastTotal = 0;
    int m_cpu = 0, m_memPct = 0, m_memUsed = 0, m_memTotal = 0;
    QVariantList m_cpuHist, m_memHist;
};

} // namespace Mux
