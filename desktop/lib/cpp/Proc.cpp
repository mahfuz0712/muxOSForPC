#include "Proc.h"

#include <QProcessEnvironment>

namespace Mux {

Proc::Proc(QObject *parent)
    : QObject(parent)
{
    connect(&m_p, &QProcess::stateChanged, this, [this] { emit runningChanged(); });
    connect(&m_p, &QProcess::readyReadStandardOutput, this, [this] {
        const QByteArray d = m_p.readAllStandardOutput();
        m_out += d;
        m_lineBuf += d;
        int nl;
        while ((nl = m_lineBuf.indexOf('\n')) >= 0) {
            emit line(QString::fromUtf8(m_lineBuf.left(nl)).trimmed());
            m_lineBuf.remove(0, nl + 1);
        }
    });
    connect(&m_p, &QProcess::readyReadStandardError, this, [this] { m_err += m_p.readAllStandardError(); });
    connect(&m_p, &QProcess::errorOccurred, this, [this](QProcess::ProcessError e) {
        if (e == QProcess::FailedToStart) {
            m_failed = true;
            emit finished(127, QString(), tr("Could not start %1").arg(m_p.program()));
        }
    });
    connect(&m_p, &QProcess::finished, this, [this](int code, QProcess::ExitStatus st) {
        if (!m_lineBuf.isEmpty()) emit line(QString::fromUtf8(m_lineBuf).trimmed());
        m_lineBuf.clear();
        emit finished(st == QProcess::NormalExit ? code : 128, QString::fromUtf8(m_out), QString::fromUtf8(m_err));
    });
}

Proc::~Proc()
{
    if (m_p.state() != QProcess::NotRunning) { m_p.disconnect(this); m_p.kill(); m_p.waitForFinished(500); }
}

bool Proc::run(const QString &program, const QStringList &args)
{
    if (running()) return false;
    m_out.clear(); m_err.clear(); m_lineBuf.clear(); m_failed = false;
    QProcessEnvironment env = QProcessEnvironment::systemEnvironment();
    env.insert(QStringLiteral("LC_ALL"), QStringLiteral("C"));
    m_p.setProcessEnvironment(env);
    m_p.start(program, args);
    return true;
}

void Proc::kill() { if (running()) m_p.kill(); }


} // namespace Mux
