#include "IdleMonitor.h"

#include <QCoreApplication>
#include <QEvent>

namespace Mux {

IdleMonitor::IdleMonitor(QObject *parent)
    : QObject(parent)
{
    m_timer.setSingleShot(true);
    connect(&m_timer, &QTimer::timeout, this, &IdleMonitor::idle);
    if (auto *app = QCoreApplication::instance())
        app->installEventFilter(this);
    rearm();
}

void IdleMonitor::setTimeoutSeconds(int s)
{
    if (m_timeout == s)
        return;
    m_timeout = s;
    emit timeoutSecondsChanged();
    rearm();
}

void IdleMonitor::setEnabled(bool e)
{
    if (m_enabled == e)
        return;
    m_enabled = e;
    emit enabledChanged();
    rearm();
}

void IdleMonitor::rearm()
{
    m_timer.stop();
    if (m_enabled && m_timeout > 0)
        m_timer.start(m_timeout * 1000);
}

bool IdleMonitor::eventFilter(QObject *watched, QEvent *event)
{
    switch (event->type()) {
    case QEvent::KeyPress:
    case QEvent::MouseMove:
    case QEvent::MouseButtonPress:
    case QEvent::Wheel:
    case QEvent::TouchBegin:
    case QEvent::TouchUpdate:
        if (m_enabled && m_timeout > 0)
            m_timer.start(m_timeout * 1000);
        break;
    default:
        break;
    }
    return QObject::eventFilter(watched, event);
}

} // namespace Mux
