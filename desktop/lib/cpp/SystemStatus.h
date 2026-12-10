#pragma once

#include <QObject>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Battery, network and volume state for the panel / lock screen.
class SystemStatus : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool hasBattery READ hasBattery NOTIFY changed)
    Q_PROPERTY(int batteryPercent READ batteryPercent NOTIFY changed)
    Q_PROPERTY(bool charging READ charging NOTIFY changed)
    Q_PROPERTY(bool networkUp READ networkUp NOTIFY changed)
    Q_PROPERTY(bool wifi READ wifi NOTIFY changed)
    Q_PROPERTY(int volume READ volume NOTIFY changed)
    Q_PROPERTY(bool muted READ muted NOTIFY changed)

public:
    explicit SystemStatus(QObject *parent = nullptr);

    bool hasBattery() const { return m_batteryPercent >= 0; }
    int batteryPercent() const { return m_batteryPercent; }
    bool charging() const { return m_charging; }
    bool networkUp() const { return m_networkUp; }
    bool wifi() const { return m_wifi; }
    int volume() const { return m_volume; }
    bool muted() const { return m_muted; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setVolume(int percent);
    Q_INVOKABLE void toggleMute();

signals:
    void changed();

private:
    void readPower();
    void readNetwork();
    void readVolume();

    QTimer m_timer;
    int m_batteryPercent = -1;
    bool m_charging = false;
    bool m_networkUp = false;
    bool m_wifi = false;
    int m_volume = -1;
    bool m_muted = false;
};

} // namespace Mux
