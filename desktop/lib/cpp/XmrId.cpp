#include "XmrId.h"

#include "Config.h"

#include <QDesktopServices>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QNetworkReply>
#include <QNetworkRequest>
#include <QSaveFile>
#include <QUrl>

namespace Mux {

XmrId::XmrId(QObject *parent)
    : QObject(parent)
{
    if (!loadToken().isEmpty() && !server().isEmpty())
        refresh();
}

QString XmrId::server() const { return Config::instance()->value(QStringLiteral("xmrid"), QStringLiteral("server"), QString()).toString(); }
QString XmrId::portal() const { return Config::instance()->value(QStringLiteral("xmrid"), QStringLiteral("portal"), QString()).toString(); }

void XmrId::setServer(const QString &url)
{
    QString u = url.trimmed();
    while (u.endsWith('/')) u.chop(1);
    Config::instance()->setValue(QStringLiteral("xmrid"), QStringLiteral("server"), u);
    emit serverChanged();
}

void XmrId::setPortal(const QString &url)
{
    Config::instance()->setValue(QStringLiteral("xmrid"), QStringLiteral("portal"), url.trimmed());
    emit serverChanged();
}

QString XmrId::tokenPath() { return QDir::homePath() + QStringLiteral("/.config/mux/xmrid-token"); }

QString XmrId::loadToken() const
{
    QFile f(tokenPath());
    return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()).trimmed() : QString();
}

void XmrId::saveToken(const QString &t)
{
    QDir().mkpath(QFileInfo(tokenPath()).absolutePath());
    QSaveFile f(tokenPath());
    if (!f.open(QIODevice::WriteOnly)) return;
    f.setPermissions(QFileDevice::ReadOwner | QFileDevice::WriteOwner);   // the token is a login credential
    f.write(t.toUtf8());
    f.commit();
}

void XmrId::fetchProfile(const QString &token, bool persist)
{
    const QUrl base(server());
    if (!base.isValid() || (base.scheme() != QLatin1String("https") && base.scheme() != QLatin1String("http"))) {
        m_error = tr("Set the XMR ID server address first (for example https://api.example.com).");
        emit changed();
        return;
    }
    m_busy = true; m_error.clear(); emit changed();
    QNetworkRequest req(QUrl(server() + QStringLiteral("/api/me")));
    req.setRawHeader("Authorization", "Bearer " + token.toUtf8());
    req.setTransferTimeout(15000);
    QNetworkReply *r = m_net.get(req);
    connect(r, &QNetworkReply::finished, this, [this, r, token, persist] {
        r->deleteLater();
        m_busy = false;
        const int code = r->attribute(QNetworkRequest::HttpStatusCodeAttribute).toInt();
        if (r->error() == QNetworkReply::NoError && code == 200) {
            const QJsonObject o = QJsonDocument::fromJson(r->readAll()).object();
            m_name = o.value("name").toString();
            m_email = o.value("email").toString();
            m_signedIn = !m_email.isEmpty();
            if (m_signedIn && persist) saveToken(token);
            if (!m_signedIn) m_error = tr("The server did not return an account.");
        } else if (code == 401 || code == 403) {
            m_signedIn = false; m_name.clear(); m_email.clear();
            QFile::remove(tokenPath());
            m_error = tr("The session token is not valid (it may have expired). Sign in on the website again.");
        } else {
            // Network trouble: keep the stored sign-in, just report it.
            m_error = tr("Could not reach the XMR ID server: %1").arg(r->errorString());
        }
        emit changed();
    });
}

void XmrId::signInWithToken(const QString &token)
{
    const QString t = token.trimmed();
    if (t.isEmpty()) { m_error = tr("Paste the session token first."); emit changed(); return; }
    fetchProfile(t, true);
}

void XmrId::refresh()
{
    const QString t = loadToken();
    if (!t.isEmpty()) fetchProfile(t, false);
}

void XmrId::signOut()
{
    QFile::remove(tokenPath());
    m_signedIn = false; m_name.clear(); m_email.clear(); m_error.clear();
    emit changed();
}

bool XmrId::openPortal()
{
    const QUrl u(portal());
    if (!u.isValid() || u.scheme().isEmpty()) { m_error = tr("Set the XMR website address first."); emit changed(); return false; }
    return QDesktopServices::openUrl(u);
}

} // namespace Mux
