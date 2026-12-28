#include "QuickSettings.h"
#include "Config.h"

#include <QDBusConnection>
#include <QDBusInterface>
#include <QDBusReply>
#include <QDBusVariant>
#include <QDBusMessage>
#include <QDir>
#include <QProcess>
#include <QFile>

namespace Mux {

namespace {

constexpr auto kPropsIface = "org.freedesktop.DBus.Properties";

QDBusConnection sysbus() { return QDBusConnection::systemBus(); }

/// Read one D-Bus property; invalid QVariant when the service/object/property does not exist.
QVariant getProp(const QString &service, const QString &path, const QString &iface, const QString &name)
{
    QDBusInterface props(service, path, QLatin1String(kPropsIface), sysbus());
    if (!props.isValid())
        return {};
    props.setTimeout(1500);
    QDBusReply<QDBusVariant> r = props.call(QStringLiteral("Get"), iface, name);
    return r.isValid() ? r.value().variant() : QVariant();
}

bool setProp(const QString &service, const QString &path, const QString &iface, const QString &name, const QVariant &v)
{
    QDBusInterface props(service, path, QLatin1String(kPropsIface), sysbus());
    if (!props.isValid())
        return false;
    props.setTimeout(3000);
    QDBusReply<void> r = props.call(QStringLiteral("Set"), iface, name, QVariant::fromValue(QDBusVariant(v)));
    return r.isValid();
}

QString readFile(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
        return {};
    return QString::fromUtf8(f.readAll()).trimmed();
}

const QString kNM = QStringLiteral("org.freedesktop.NetworkManager");
const QString kNMPath = QStringLiteral("/org/freedesktop/NetworkManager");
const QString kBluez = QStringLiteral("org.bluez");

} // namespace

QuickSettings::QuickSettings(QObject *parent)
    : QObject(parent)
{
    m_debounce.setSingleShot(true);
    m_debounce.setInterval(150);
    connect(&m_debounce, &QTimer::timeout, this, &QuickSettings::refresh);

    // Signals do most of the work; the slow poll only catches state with no D-Bus signal (backlight).
    m_poll.setInterval(15000);
    connect(&m_poll, &QTimer::timeout, this, &QuickSettings::refresh);
    m_poll.start();

    connect(Config::instance(), &Config::changed, this, &QuickSettings::prefsChanged);
    connectSignals();
    refresh();
}

void QuickSettings::connectSignals()
{
    auto bus = sysbus();
    if (!bus.isConnected())
        return;
    // Any property change on these services triggers a debounced re-read.
    bus.connect(kNM, QString(), QLatin1String(kPropsIface), QStringLiteral("PropertiesChanged"), this, SLOT(scheduleRefresh()));
    bus.connect(kNM, kNMPath, kNM, QStringLiteral("StateChanged"), this, SLOT(scheduleRefresh()));
    bus.connect(kBluez, QString(), QLatin1String(kPropsIface), QStringLiteral("PropertiesChanged"), this, SLOT(scheduleRefresh()));
    bus.connect(QStringLiteral("net.hadess.PowerProfiles"), QString(), QLatin1String(kPropsIface),
                QStringLiteral("PropertiesChanged"), this, SLOT(scheduleRefresh()));
    bus.connect(QStringLiteral("org.freedesktop.UPower.PowerProfiles"), QString(), QLatin1String(kPropsIface),
                QStringLiteral("PropertiesChanged"), this, SLOT(scheduleRefresh()));
}

void QuickSettings::refresh()
{
    readNetworkManager();
    readBluetooth();
    readBacklight();
    readPowerProfiles();
    readSensorProxy();
    emit changed();
}

// ---- NetworkManager --------------------------------------------------------------------------
void QuickSettings::readNetworkManager()
{
    m_wifiPath.clear();
    m_ssid.clear();
    m_wifiState = 0;

    const QVariant en = getProp(kNM, kNMPath, kNM, QStringLiteral("WirelessEnabled"));
    if (!en.isValid()) {           // NetworkManager is not running / not installed
        m_wifiEnabled = false;
        return;
    }
    m_wifiEnabled = en.toBool();
    m_wifiHwEnabled = getProp(kNM, kNMPath, kNM, QStringLiteral("WirelessHardwareEnabled")).toBool();

    QDBusInterface nm(kNM, kNMPath, kNM, sysbus());
    QDBusReply<QList<QDBusObjectPath>> devs = nm.call(QStringLiteral("GetDevices"));
    if (!devs.isValid())
        return;
    for (const QDBusObjectPath &d : devs.value()) {
        const QString dev = QStringLiteral("org.freedesktop.NetworkManager.Device");
        // NM_DEVICE_TYPE_WIFI == 2
        if (getProp(kNM, d.path(), dev, QStringLiteral("DeviceType")).toUInt() != 2)
            continue;
        m_wifiPath = d.path();
        m_wifiState = getProp(kNM, d.path(), dev, QStringLiteral("State")).toInt();
        const QVariant ap = getProp(kNM, d.path(), QStringLiteral("org.freedesktop.NetworkManager.Device.Wireless"),
                                    QStringLiteral("ActiveAccessPoint"));
        const QString apPath = ap.value<QDBusObjectPath>().path();
        if (apPath.size() > 1) {
            const QVariant ssid = getProp(kNM, apPath, QStringLiteral("org.freedesktop.NetworkManager.AccessPoint"),
                                          QStringLiteral("Ssid"));
            m_ssid = QString::fromUtf8(ssid.toByteArray());
        }
        break;
    }
}

QString QuickSettings::wifiStatus() const
{
    if (!wifiAvailable())
        return tr("Unavailable");
    if (!m_wifiHwEnabled)
        return tr("Blocked (hardware switch)");
    if (!m_wifiEnabled)
        return tr("Off");
    if (m_wifiState == 100) // NM_DEVICE_STATE_ACTIVATED
        return m_ssid.isEmpty() ? tr("Connected") : m_ssid;
    if (m_wifiState >= 40 && m_wifiState < 100)
        return tr("Connecting…");
    return tr("Not connected");
}

void QuickSettings::setWifiEnabled(bool on)
{
    if (setProp(kNM, kNMPath, kNM, QStringLiteral("WirelessEnabled"), on))
        m_wifiEnabled = on;
    scheduleRefresh();
    emit changed();
}

// ---- Bluetooth -------------------------------------------------------------------------------
void QuickSettings::readBluetooth()
{
    m_btPath.clear();
    m_btPowered = false;
    for (int i = 0; i < 4; ++i) {
        const QString path = QStringLiteral("/org/bluez/hci%1").arg(i);
        const QVariant p = getProp(kBluez, path, QStringLiteral("org.bluez.Adapter1"), QStringLiteral("Powered"));
        if (p.isValid()) {
            m_btPath = path;
            m_btPowered = p.toBool();
            return;
        }
    }
}

void QuickSettings::setBluetoothEnabled(bool on)
{
    if (!bluetoothAvailable())
        return;
    const QString iface = QStringLiteral("org.bluez.Adapter1");
    if (on) {
        // A soft-blocked radio (rfkill) makes BlueZ refuse "Powered = true" with org.bluez.Error.Blocked. Lift the block first.
        QProcess::execute(QStringLiteral("rfkill"), {QStringLiteral("unblock"), QStringLiteral("bluetooth")});
    }
    bool ok = setProp(kBluez, m_btPath, iface, QStringLiteral("Powered"), on);
    if (!ok && on) {
        QProcess::execute(QStringLiteral("bluetoothctl"), {QStringLiteral("power"), QStringLiteral("on")});
        ok = getProp(kBluez, m_btPath, iface, QStringLiteral("Powered")).toBool();
    }
    if (ok)
        m_btPowered = on;
    if (on && ok) {
        setProp(kBluez, m_btPath, iface, QStringLiteral("Pairable"), true);
    } else if (!on) {
        m_btVisible = false;
        m_btDiscovering = false;
    }
    scheduleRefresh();
    emit changed();
}

// Visible to other devices (phones, laptops) so they can find and pair with this computer. Only while a Bluetooth screen is open.
void QuickSettings::setBluetoothVisible(bool on)
{
    if (!bluetoothAvailable() || !m_btPowered)
        return;
    const QString iface = QStringLiteral("org.bluez.Adapter1");
    if (on) {
        setProp(kBluez, m_btPath, iface, QStringLiteral("Pairable"), true);
        setProp(kBluez, m_btPath, iface, QStringLiteral("DiscoverableTimeout"), QVariant::fromValue<uint>(0));
    }
    setProp(kBluez, m_btPath, iface, QStringLiteral("Discoverable"), on);
    m_btVisible = on;
}

// Scan for nearby devices while a list is on screen. BlueZ ties discovery to this process, so it ends if we exit.
void QuickSettings::setBluetoothScanning(bool on)
{
    if (!bluetoothAvailable() || !m_btPowered)
        return;
    if (on == m_btDiscovering)
        return;
    QDBusInterface adapter(kBluez, m_btPath, QStringLiteral("org.bluez.Adapter1"), sysbus());
    if (!adapter.isValid())
        return;
    adapter.setTimeout(3000);
    const QDBusMessage r = adapter.call(on ? QStringLiteral("StartDiscovery") : QStringLiteral("StopDiscovery"));
    if (r.type() != QDBusMessage::ErrorMessage)
        m_btDiscovering = on;
}

// ---- Airplane mode ---------------------------------------------------------------------------
bool QuickSettings::airplane() const
{
    // On when every radio we can control is off.
    const bool wifiOff = !wifiAvailable() || !m_wifiEnabled;
    const bool btOff = !bluetoothAvailable() || !m_btPowered;
    return airplaneAvailable() && wifiOff && btOff;
}

void QuickSettings::setAirplane(bool on)
{
    if (wifiAvailable())
        setWifiEnabled(!on);
    if (bluetoothAvailable())
        setBluetoothEnabled(!on);
}

// ---- Backlight -------------------------------------------------------------------------------
void QuickSettings::readBacklight()
{
    m_blName.clear();
    m_blMax = 0;
    const QDir dir(QStringLiteral("/sys/class/backlight"));
    for (const QString &name : dir.entryList(QDir::Dirs | QDir::NoDotAndDotDot)) {
        const int max = readFile(dir.filePath(name + QStringLiteral("/max_brightness"))).toInt();
        if (max <= 0)
            continue;
        m_blName = name;
        m_blMax = max;
        m_blRaw = readFile(dir.filePath(name + QStringLiteral("/brightness"))).toInt();
        return;
    }
}

void QuickSettings::setBrightness(int percent)
{
    if (!brightnessAvailable())
        return;
    percent = qBound(1, percent, 100); // never 0: a black screen is not recoverable for the user
    const int raw = qMax(1, qRound(double(m_blMax) * percent / 100.0));
    // systemd-logind lets the active session set backlight brightness without root.
    QDBusInterface session(QStringLiteral("org.freedesktop.login1"), QStringLiteral("/org/freedesktop/login1/session/auto"),
                           QStringLiteral("org.freedesktop.login1.Session"), sysbus());
    if (!session.isValid())
        return;
    session.setTimeout(1500);
    QDBusMessage reply = session.call(QStringLiteral("SetBrightness"), QStringLiteral("backlight"), m_blName, uint(raw));
    if (reply.type() == QDBusMessage::ReplyMessage) {
        m_blRaw = raw;
        emit changed();
    }
}

// ---- Battery saver (power-profiles-daemon) ---------------------------------------------------
void QuickSettings::readPowerProfiles()
{
    struct Cand { const char *svc, *path, *iface; };
    static const Cand cands[] = {
        { "org.freedesktop.UPower.PowerProfiles", "/org/freedesktop/UPower/PowerProfiles", "org.freedesktop.UPower.PowerProfiles" },
        { "net.hadess.PowerProfiles", "/net/hadess/PowerProfiles", "net.hadess.PowerProfiles" },
    };
    m_ppService.clear();
    for (const Cand &c : cands) {
        const QVariant v = getProp(QString::fromLatin1(c.svc), QString::fromLatin1(c.path),
                                   QString::fromLatin1(c.iface), QStringLiteral("ActiveProfile"));
        if (v.isValid()) {
            m_ppService = QString::fromLatin1(c.svc);
            m_ppPath = QString::fromLatin1(c.path);
            m_ppIface = QString::fromLatin1(c.iface);
            m_profile = v.toString();
            m_powerSaver = m_profile == QLatin1String("power-saver");
            return;
        }
    }
    m_powerSaver = false;
    m_profile.clear();
}

bool QuickSettings::setPowerProfile(const QString &profile)
{
    if (!powerSaverAvailable()) return false;
    if (profile != QLatin1String("power-saver") && profile != QLatin1String("balanced") && profile != QLatin1String("performance")) return false;
    const bool ok = setProp(m_ppService, m_ppPath, m_ppIface, QStringLiteral("ActiveProfile"), profile);
    readPowerProfiles();
    emit changed();
    return ok && m_profile == profile;
}

void QuickSettings::setPowerSaver(bool on)
{
    if (!powerSaverAvailable())
        return;
    if (setProp(m_ppService, m_ppPath, m_ppIface, QStringLiteral("ActiveProfile"),
                on ? QStringLiteral("power-saver") : QStringLiteral("balanced")))
        m_powerSaver = on;
    scheduleRefresh();
    emit changed();
}

// ---- Auto-rotate -----------------------------------------------------------------------------
void QuickSettings::readSensorProxy()
{
    m_autoRotate = getProp(QStringLiteral("net.hadess.SensorProxy"), QStringLiteral("/net/hadess/SensorProxy"),
                           QStringLiteral("net.hadess.SensorProxy"), QStringLiteral("HasAccelerometer")).toBool();
}

// ---- Shell preferences -----------------------------------------------------------------------
static bool pref(const char *key, bool def)
{
    return Config::instance()->value(QStringLiteral("quicksettings"), QString::fromLatin1(key), def).toBool();
}
static void setPref(const char *key, bool v)
{
    Config::instance()->setValue(QStringLiteral("quicksettings"), QString::fromLatin1(key), v);
}

bool QuickSettings::darkMode() const { return pref("dark_mode", true); }
bool QuickSettings::doNotDisturb() const { return pref("do_not_disturb", false); }
bool QuickSettings::nightLight() const { return pref("night_light", false); }
void QuickSettings::setDarkMode(bool on) { setPref("dark_mode", on); emit prefsChanged(); }
void QuickSettings::setDoNotDisturb(bool on) { setPref("do_not_disturb", on); emit prefsChanged(); }
void QuickSettings::setNightLight(bool on) { setPref("night_light", on); emit prefsChanged(); }

} // namespace Mux
