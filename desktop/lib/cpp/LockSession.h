#pragma once

#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

class QQmlEngine;
class QJSEngine;

namespace Mux {

class GreetdClient;

/// The API every lock screen / login screen theme talks to.
///
///  - In the desktop session (muxwm) it authenticates the current user through PAM ("mux-lock").
///  - In the greeter (mux-greeter) it drives greetd and starts the session on success.
///
/// Themes only ever call authenticate() and react to succeeded()/failed(); they can never
/// unlock the session by themselves.
class LockSession : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString userName READ userName NOTIFY userChanged)
    Q_PROPERTY(QString fullName READ fullName NOTIFY userChanged)
    Q_PROPERTY(QUrl avatarUrl READ avatarUrl NOTIFY userChanged)
    Q_PROPERTY(QStringList users READ users CONSTANT)
    Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
    Q_PROPERTY(bool greeterMode READ greeterMode CONSTANT)

public:
    explicit LockSession(QObject *parent = nullptr);
    static LockSession *instance();
    static LockSession *create(QQmlEngine *, QJSEngine *);

    /// Must be called before the QML engine loads (greeter only).
    static void setGreeterMode(bool on);

    QString userName() const { return m_user; }
    QString fullName() const { return m_fullName; }
    QUrl avatarUrl() const { return m_avatar; }
    QStringList users() const { return m_users; }
    bool busy() const { return m_busy; }
    bool greeterMode() const;

    Q_INVOKABLE void authenticate(const QString &password);
    Q_INVOKABLE void selectUser(const QString &name);
    Q_INVOKABLE void cycleUser();

signals:
    void succeeded();
    void failed(const QString &message);
    void userChanged();
    void busyChanged();

private:
    void setBusy(bool b);
    void finish(bool ok, const QString &message);
    void loadUser(const QString &name);
    static bool pamAuthenticate(const QString &user, QByteArray password);

    QString m_user;
    QString m_fullName;
    QUrl m_avatar;
    QStringList m_users;
    bool m_busy = false;
    GreetdClient *m_greetd = nullptr;
};

} // namespace Mux
