#pragma once

#include <QObject>
#include <QUrl>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Discovers lock screen themes (directories containing Main.qml) and resolves the active one.
/// A broken or missing user theme always falls back to the built-in "default" theme.
class LockThemes : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QStringList themes READ themes NOTIFY changed)
    Q_PROPERTY(QUrl currentUrl READ currentUrl NOTIFY changed)
    Q_PROPERTY(QUrl defaultUrl READ defaultUrl NOTIFY changed)

public:
    explicit LockThemes(QObject *parent = nullptr);

    QStringList themes() const;
    QUrl currentUrl() const;
    QUrl defaultUrl() const;

    Q_INVOKABLE QUrl urlFor(const QString &name) const;
    Q_INVOKABLE QVariantMap info(const QString &name) const; // name, description, author, path
    Q_INVOKABLE void refresh();

signals:
    void changed();

private:
    static QStringList searchDirs();
};

} // namespace Mux
