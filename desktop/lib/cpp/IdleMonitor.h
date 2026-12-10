#pragma once

#include <QObject>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Emits idle() after `timeoutSeconds` without keyboard / pointer / touch input in this process.
class IdleMonitor : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(int timeoutSeconds READ timeoutSeconds WRITE setTimeoutSeconds NOTIFY timeoutSecondsChanged)
    Q_PROPERTY(bool enabled READ enabled WRITE setEnabled NOTIFY enabledChanged)

public:
    explicit IdleMonitor(QObject *parent = nullptr);

    int timeoutSeconds() const { return m_timeout; }
    void setTimeoutSeconds(int s);
    bool enabled() const { return m_enabled; }
    void setEnabled(bool e);

signals:
    void idle();
    void timeoutSecondsChanged();
    void enabledChanged();

protected:
    bool eventFilter(QObject *watched, QEvent *event) override;

private:
    void rearm();

    QTimer m_timer;
    int m_timeout = 600;
    bool m_enabled = true;
};

} // namespace Mux
