#pragma once

#include <QFileSystemWatcher>
#include <QObject>
#include <QSettings>
#include <QVariant>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

namespace Mux {

/// User configuration (~/.config/mux/mux.conf, INI) layered over /etc/mux/mux.conf.
/// Every process (compositor, settings app, ...) sees changes live via a file watcher.
class Config : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString wallpaper READ wallpaper WRITE setWallpaper NOTIFY changed)
    Q_PROPERTY(QString wallpaperStyle READ wallpaperStyle WRITE setWallpaperStyle NOTIFY changed)
    Q_PROPERTY(QString lockscreenTheme READ lockscreenTheme WRITE setLockscreenTheme NOTIFY changed)
    Q_PROPERTY(int lockTimeoutMinutes READ lockTimeoutMinutes WRITE setLockTimeoutMinutes NOTIFY changed)
    Q_PROPERTY(QString accentColor READ accentColor WRITE setAccentColor NOTIFY changed)
    Q_PROPERTY(int glowLevel READ glowLevel WRITE setGlowLevel NOTIFY changed)
    Q_PROPERTY(int uiOpacity READ uiOpacity WRITE setUiOpacity NOTIFY changed)
    Q_PROPERTY(QString userConfigPath READ userConfigPath CONSTANT)
    Q_PROPERTY(QStringList dataDirs READ dataDirs CONSTANT)

public:
    explicit Config(QObject *parent = nullptr);
    static Config *instance();
    static Config *create(QQmlEngine *, QJSEngine *);

    QString wallpaper() const;
    void setWallpaper(const QString &path);
    QString wallpaperStyle() const; // fit | fill | stretch | center | tile
    void setWallpaperStyle(const QString &style);
    QString lockscreenTheme() const;
    void setLockscreenTheme(const QString &name);
    int lockTimeoutMinutes() const;
    void setLockTimeoutMinutes(int minutes);
    QString accentColor() const;   // "#rrggbb", default MUX cyan
    void setAccentColor(const QString &c);
    int glowLevel() const;         // 0..100, 0 = no glow (cheaper to draw)
    void setGlowLevel(int v);
    int uiOpacity() const;         // 40..100, how opaque panels and windows are
    void setUiOpacity(int v);
    QString userConfigPath() const { return m_userPath; }
    QStringList dataDirs() const;

    Q_INVOKABLE QVariant value(const QString &group, const QString &key, const QVariant &def = {}) const;
    Q_INVOKABLE void setValue(const QString &group, const QString &key, const QVariant &v);

signals:
    void changed();

private:
    void reload();

    QString m_userPath;
    mutable QSettings m_user;
    mutable QSettings m_system;
    QFileSystemWatcher m_watcher;
};

} // namespace Mux
