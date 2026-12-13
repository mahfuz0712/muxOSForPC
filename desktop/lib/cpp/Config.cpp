#include "Config.h"
#include "Runtime.h"

#include <QColor>
#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QJSEngine>
#include <QQmlEngine>
#include <QStandardPaths>

namespace Mux {

static QString userConfigFile()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation)
           + QStringLiteral("/mux/mux.conf");
}

Config::Config(QObject *parent)
    : QObject(parent)
    , m_userPath(userConfigFile())
    , m_user(m_userPath, QSettings::IniFormat)
    , m_system(QStringLiteral("/etc/mux/mux.conf"), QSettings::IniFormat)
{
    const QString dir = QFileInfo(m_userPath).absolutePath();
    QDir().mkpath(dir);
    m_watcher.addPath(dir);
    if (QFileInfo::exists(m_userPath))
        m_watcher.addPath(m_userPath);
    connect(&m_watcher, &QFileSystemWatcher::fileChanged, this, &Config::reload);
    connect(&m_watcher, &QFileSystemWatcher::directoryChanged, this, &Config::reload);
}

Config *Config::instance()
{
    static Config *inst = new Config(QCoreApplication::instance());
    return inst;
}

Config *Config::create(QQmlEngine *, QJSEngine *)
{
    QJSEngine::setObjectOwnership(instance(), QJSEngine::CppOwnership);
    return instance();
}

void Config::reload()
{
    m_user.sync();
    m_system.sync();
    // Atomic file replacement drops the watch; re-arm it.
    if (QFileInfo::exists(m_userPath) && !m_watcher.files().contains(m_userPath))
        m_watcher.addPath(m_userPath);
    emit changed();
}

QVariant Config::value(const QString &group, const QString &key, const QVariant &def) const
{
    const QString k = group + QLatin1Char('/') + key;
    if (m_user.contains(k))
        return m_user.value(k);
    return m_system.value(k, def);
}

void Config::setValue(const QString &group, const QString &key, const QVariant &v)
{
    m_user.setValue(group + QLatin1Char('/') + key, v);
    m_user.sync();
    emit changed();
}

QStringList Config::dataDirs() const { return Mux::dataDirs(); }

QString Config::wallpaper() const
{
    return value(QStringLiteral("appearance"), QStringLiteral("wallpaper"),
                 QStringLiteral("/usr/share/mux/wallpapers/muxos-milky-way.png")).toString();
}
void Config::setWallpaper(const QString &p) { setValue(QStringLiteral("appearance"), QStringLiteral("wallpaper"), p); }

QString Config::wallpaperStyle() const
{
    return value(QStringLiteral("appearance"), QStringLiteral("wallpaper_style"), QStringLiteral("fill")).toString();
}
void Config::setWallpaperStyle(const QString &s) { setValue(QStringLiteral("appearance"), QStringLiteral("wallpaper_style"), s); }

QString Config::lockscreenTheme() const
{
    return value(QStringLiteral("lockscreen"), QStringLiteral("theme"), QStringLiteral("default")).toString();
}
void Config::setLockscreenTheme(const QString &n) { setValue(QStringLiteral("lockscreen"), QStringLiteral("theme"), n); }

int Config::lockTimeoutMinutes() const
{
    return value(QStringLiteral("lockscreen"), QStringLiteral("timeout_minutes"), 10).toInt();
}
void Config::setLockTimeoutMinutes(int m) { setValue(QStringLiteral("lockscreen"), QStringLiteral("timeout_minutes"), m); }

QString Config::accentColor() const
{
    const QString c = value(QStringLiteral("appearance"), QStringLiteral("accent"), QStringLiteral("#00D9F5")).toString();
    return QColor::isValidColorName(c) ? c : QStringLiteral("#00D9F5");
}
void Config::setAccentColor(const QString &c)
{
    if (QColor::isValidColorName(c))
        setValue(QStringLiteral("appearance"), QStringLiteral("accent"), c);
}

int Config::glowLevel() const
{
    return qBound(0, value(QStringLiteral("appearance"), QStringLiteral("glow"), 35).toInt(), 100);
}
void Config::setGlowLevel(int v) { setValue(QStringLiteral("appearance"), QStringLiteral("glow"), qBound(0, v, 100)); }

int Config::uiOpacity() const
{
    return qBound(40, value(QStringLiteral("appearance"), QStringLiteral("opacity"), 92).toInt(), 100);
}
void Config::setUiOpacity(int v) { setValue(QStringLiteral("appearance"), QStringLiteral("opacity"), qBound(40, v, 100)); }

} // namespace Mux
