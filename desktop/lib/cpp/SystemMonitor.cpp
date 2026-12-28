#include "SystemMonitor.h"

#include <QFile>

namespace Mux {

static constexpr int kHistory = 30;

SystemMonitor::SystemMonitor(QObject *parent)
    : QObject(parent)
{
    for (int i = 0; i < kHistory; ++i) { m_cpuHist << 0; m_memHist << 0; }
    m_timer.setInterval(2000);
    connect(&m_timer, &QTimer::timeout, this, &SystemMonitor::sample);
    sample();
    m_timer.start();
}

bool SystemMonitor::parseCpuLine(const QByteArray &line, quint64 &busy, quint64 &total)
{
    if (!line.startsWith("cpu "))
        return false;
    const QList<QByteArray> f = line.simplified().split(' ');
    if (f.size() < 8)
        return false;
    quint64 v[8] = {};
    for (int i = 0; i < 8; ++i) {
        bool ok = false;
        v[i] = f.at(i + 1).toULongLong(&ok);
        if (!ok)
            return false;
    }
    // user nice system idle iowait irq softirq steal
    const quint64 idle = v[3] + v[4];
    total = v[0] + v[1] + v[2] + v[3] + v[4] + v[5] + v[6] + v[7];
    busy = total - idle;
    return true;
}

bool SystemMonitor::parseMeminfo(const QByteArray &text, int &usedMb, int &totalMb)
{
    qint64 total = -1, avail = -1;
    for (const QByteArray &l : text.split('\n')) {
        if (l.startsWith("MemTotal:"))
            total = l.simplified().split(' ').value(1).toLongLong();
        else if (l.startsWith("MemAvailable:"))
            avail = l.simplified().split(' ').value(1).toLongLong();
    }
    if (total <= 0 || avail < 0)
        return false;
    totalMb = int(total / 1024);
    usedMb = int((total - avail) / 1024);
    return true;
}

void SystemMonitor::sample()
{
    QFile st(QStringLiteral("/proc/stat"));
    if (st.open(QIODevice::ReadOnly)) {
        quint64 busy = 0, total = 0;
        if (parseCpuLine(st.readLine(256), busy, total)) {
            if (m_lastTotal > 0 && total > m_lastTotal)
                m_cpu = int(100.0 * double(busy - m_lastBusy) / double(total - m_lastTotal) + 0.5);
            m_lastBusy = busy;
            m_lastTotal = total;
        }
    }
    QFile mi(QStringLiteral("/proc/meminfo"));
    if (mi.open(QIODevice::ReadOnly)) {
        int used = 0, tot = 0;
        if (parseMeminfo(mi.read(2048), used, tot)) {
            m_memUsed = used;
            m_memTotal = tot;
            m_memPct = tot > 0 ? int(100.0 * used / tot + 0.5) : 0;
        }
    }
    m_cpu = qBound(0, m_cpu, 100);
    m_cpuHist.removeFirst();
    m_cpuHist << m_cpu;
    m_memHist.removeFirst();
    m_memHist << m_memPct;
    emit changed();
}

} // namespace Mux
