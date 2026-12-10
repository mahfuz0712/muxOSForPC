#include "LockThemes.h"
#include "Config.h"
#include "Runtime.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>

namespace Mux {

LockThemes::LockThemes(QObject *parent)
    : QObject(parent)
{
    connect(Config::instance(), &Config::changed, this, &LockThemes::changed);
}

QStringList LockThemes::searchDirs()
{
    QStringList dirs;
    for (const QString &d : dataDirs())
        dirs << d + QStringLiteral("/lockscreens");
    return dirs;
}

QStringList LockThemes::themes() const
{
    QStringList names;
    for (const QString &dir : searchDirs()) {
        const auto entries = QDir(dir).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
        for (const QString &e : entries) {
            if (QFileInfo::exists(dir + QLatin1Char('/') + e + QStringLiteral("/Main.qml")) && !names.contains(e))
                names << e;
        }
    }
    names.sort();
    return names;
}

QUrl LockThemes::urlFor(const QString &name) const
{
    if (name.isEmpty() || name.contains(QLatin1Char('/')))
        return {};
    for (const QString &dir : searchDirs()) {
        const QString path = dir + QLatin1Char('/') + name + QStringLiteral("/Main.qml");
        if (QFileInfo::exists(path))
            return QUrl::fromLocalFile(path);
    }
    return {};
}

QUrl LockThemes::defaultUrl() const { return urlFor(QStringLiteral("default")); }

QUrl LockThemes::currentUrl() const
{
    const QUrl u = urlFor(Config::instance()->lockscreenTheme());
    return u.isValid() ? u : defaultUrl();
}

QVariantMap LockThemes::info(const QString &name) const
{
    QVariantMap m;
    m.insert(QStringLiteral("name"), name);
    const QUrl u = urlFor(name);
    if (!u.isValid())
        return m;
    const QString dir = QFileInfo(u.toLocalFile()).absolutePath();
    m.insert(QStringLiteral("path"), dir);
    QFile f(dir + QStringLiteral("/metadata.json"));
    if (f.open(QIODevice::ReadOnly)) {
        const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
        for (auto it = o.begin(); it != o.end(); ++it)
            m.insert(it.key(), it.value().toVariant());
    }
    return m;
}

void LockThemes::refresh() { emit changed(); }

} // namespace Mux
