#pragma once

#include <QObject>
#include <QTimer>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Backend of the Quick Settings panel. Talks to Debian's own services over D-Bus:
///   Wi-Fi / airplane  → NetworkManager (system bus)
///   Bluetooth         → BlueZ (system bus)
///   Brightness        → /sys/class/backlight (read) + systemd-logind SetBrightness (write, no root)
///   Battery saver     → power-profiles-daemon (system bus)
///   Auto-rotate       → iio-sensor-proxy (presence only)
/// Dark mode, Do Not Disturb and Night Light are shell preferences stored in mux.conf.
/// Every capability has an `*Available` flag; the UI shows "Unavailable" instead of faking state.
class QuickSettings : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON

    Q_PROPERTY(bool wifiAvailable READ wifiAvailable NOTIFY changed)
    Q_PROPERTY(bool wifiEnabled READ wifiEnabled NOTIFY changed)
    Q_PROPERTY(QString wifiSsid READ wifiSsid NOTIFY changed)
    Q_PROPERTY(QString wifiStatus READ wifiStatus NOTIFY changed)

    Q_PROPERTY(bool bluetoothAvailable READ bluetoothAvailable NOTIFY changed)
    Q_PROPERTY(bool bluetoothEnabled READ bluetoothEnabled NOTIFY changed)

    Q_PROPERTY(bool airplaneAvailable READ airplaneAvailable NOTIFY changed)
    Q_PROPERTY(bool airplane READ airplane NOTIFY changed)

    Q_PROPERTY(bool brightnessAvailable READ brightnessAvailable NOTIFY changed)
    Q_PROPERTY(int brightness READ brightness NOTIFY changed)

    Q_PROPERTY(bool powerSaverAvailable READ powerSaverAvailable NOTIFY changed)
    Q_PROPERTY(bool powerSaver READ powerSaver NOTIFY changed)
    Q_PROPERTY(QString powerProfile READ powerProfile NOTIFY changed)   // power-saver | balanced | performance | ""

    Q_PROPERTY(bool autoRotateAvailable READ autoRotateAvailable NOTIFY changed)

    Q_PROPERTY(bool darkMode READ darkMode WRITE setDarkMode NOTIFY prefsChanged)
    Q_PROPERTY(bool doNotDisturb READ doNotDisturb WRITE setDoNotDisturb NOTIFY prefsChanged)
    Q_PROPERTY(bool nightLight READ nightLight WRITE setNightLight NOTIFY prefsChanged)

public:
    explicit QuickSettings(QObject *parent = nullptr);

    bool wifiAvailable() const { return m_wifiPath.size() > 1; }
    bool wifiEnabled() const { return m_wifiEnabled; }
    QString wifiSsid() const { return m_ssid; }
    QString wifiStatus() const;

    bool bluetoothAvailable() const { return !m_btPath.isEmpty(); }
    bool bluetoothEnabled() const { return m_btPowered; }

    bool airplaneAvailable() const { return wifiAvailable() || bluetoothAvailable(); }
    bool airplane() const;

    bool brightnessAvailable() const { return !m_blName.isEmpty() && m_blMax > 0; }
    int brightness() const { return m_blMax > 0 ? qRound(100.0 * m_blRaw / m_blMax) : 0; }

    bool powerSaverAvailable() const { return !m_ppService.isEmpty(); }
    bool powerSaver() const { return m_powerSaver; }
    QString powerProfile() const { return m_profile; }

    bool autoRotateAvailable() const { return m_autoRotate; }

    bool darkMode() const;
    bool doNotDisturb() const;
    bool nightLight() const;
    void setDarkMode(bool on);
    void setDoNotDisturb(bool on);
    void setNightLight(bool on);

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void setWifiEnabled(bool on);
    Q_INVOKABLE void setBluetoothEnabled(bool on);
    Q_INVOKABLE void setBluetoothVisible(bool on);
    Q_INVOKABLE void setBluetoothScanning(bool on);
    Q_INVOKABLE void setAirplane(bool on);
    Q_INVOKABLE void setBrightness(int percent);
    Q_INVOKABLE void setPowerSaver(bool on);
    /// profile: power-saver | balanced | performance. Returns false when the daemon refuses (e.g. no performance mode).
    Q_INVOKABLE bool setPowerProfile(const QString &profile);

signals:
    void changed();
    void prefsChanged();

private slots:
    void scheduleRefresh() { m_debounce.start(); }

private:
    void connectSignals();
    void readNetworkManager();
    void readBluetooth();
    void readBacklight();
    void readPowerProfiles();
    void readSensorProxy();

    QString m_wifiPath;          // NetworkManager device object path of the first Wi-Fi device
    bool m_wifiEnabled = false;
    bool m_wifiHwEnabled = true;
    int m_wifiState = 0;         // NMDeviceState
    QString m_ssid;

    QString m_btPath;            // /org/bluez/hciN
    bool m_btVisible = false;
    bool m_btDiscovering = false;
    bool m_btPowered = false;

    QString m_blName;
    int m_blRaw = 0;
    int m_blMax = 0;

    QString m_ppService, m_ppPath, m_ppIface;
    bool m_powerSaver = false;
    QString m_profile;

    bool m_autoRotate = false;

    QTimer m_debounce;
    QTimer m_poll;
};

} // namespace Mux
