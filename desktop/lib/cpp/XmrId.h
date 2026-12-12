#pragma once

#include <QNetworkAccessManager>
#include <QObject>
#include <QString>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// XMR ID (the XMR Lab account system: Google sign-in on the web, session JWT for clients).
/// A session token obtained on the XMR website can be used here; the profile is read from GET <server>/api/me.
/// The server address is not hard-coded: it comes from ~/.config/mux/mux.conf [xmrid] server=.
class XmrId : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString server READ server WRITE setServer NOTIFY serverChanged)
    Q_PROPERTY(QString portal READ portal WRITE setPortal NOTIFY serverChanged)
    Q_PROPERTY(bool signedIn READ signedIn NOTIFY changed)
    Q_PROPERTY(bool busy READ busy NOTIFY changed)
    Q_PROPERTY(QString name READ name NOTIFY changed)
    Q_PROPERTY(QString email READ email NOTIFY changed)
    Q_PROPERTY(QString error READ error NOTIFY changed)

public:
    explicit XmrId(QObject *parent = nullptr);

    QString server() const;
    void setServer(const QString &url);
    QString portal() const;
    void setPortal(const QString &url);
    bool signedIn() const { return m_signedIn; }
    bool busy() const { return m_busy; }
    QString name() const { return m_name; }
    QString email() const { return m_email; }
    QString error() const { return m_error; }

    Q_INVOKABLE void signInWithToken(const QString &token);
    Q_INVOKABLE void refresh();
    Q_INVOKABLE void signOut();
    /// Opens the XMR website (sign-up / sign-in page) in the default browser.
    Q_INVOKABLE bool openPortal();

signals:
    void changed();
    void serverChanged();

private:
    static QString tokenPath();
    QString loadToken() const;
    void saveToken(const QString &t);
    void fetchProfile(const QString &token, bool persist);

    QNetworkAccessManager m_net;
    bool m_signedIn = false, m_busy = false;
    QString m_name, m_email, m_error;
};

} // namespace Mux
