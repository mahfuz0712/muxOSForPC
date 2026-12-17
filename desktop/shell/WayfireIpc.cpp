#include "WayfireIpc.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <QLocalSocket>
#include <QTimer>
#include <QtEndian>

WayfireIpc::WayfireIpc(QObject *parent) : QObject(parent)
{
    auto *t = new QTimer(this);
    t->setInterval(1000);
    connect(t, &QTimer::timeout, this, &WayfireIpc::refresh);
    t->start();
    QTimer::singleShot(500, this, &WayfireIpc::refresh);
}

void WayfireIpc::request(const QString &method, const QJsonObject &data, std::function<void(const QJsonDocument &)> cb)
{
    const QString path = qEnvironmentVariable("WAYFIRE_SOCKET");
    if (path.isEmpty()) {
        m_error = QStringLiteral("WAYFIRE_SOCKET not set");
        return;
    }
    auto *sock = new QLocalSocket(this);
    auto *buf = new QByteArray;
    connect(sock, &QLocalSocket::connected, this, [=] {
        const QByteArray body = QJsonDocument(QJsonObject{{"method", method}, {"data", data}}).toJson(QJsonDocument::Compact);
        quint32 len = body.size();
        QByteArray msg(reinterpret_cast<const char *>(&len), 4);
        sock->write(msg + body);
    });
    connect(sock, &QLocalSocket::readyRead, this, [=] {
        buf->append(sock->readAll());
        if (buf->size() < 4)
            return;
        quint32 len;
        memcpy(&len, buf->constData(), 4);
        if (quint32(buf->size()) < 4 + len)
            return;
        const auto doc = QJsonDocument::fromJson(buf->mid(4, len));
        if (cb)
            cb(doc);
        sock->disconnectFromServer();
    });
    connect(sock, &QLocalSocket::errorOccurred, this, [=] {
        m_error = sock->errorString();
        sock->deleteLater();
        delete buf;
    });
    connect(sock, &QLocalSocket::disconnected, this, [=] {
        sock->deleteLater();
        delete buf;
    });
    sock->connectToServer(path);
}

void WayfireIpc::refresh()
{
    request(QStringLiteral("window-rules/list-views"), {}, [this](const QJsonDocument &doc) {
        QVariantList out;
        for (const QJsonValue &v : doc.array()) {
            const QJsonObject o = v.toObject();
            if (o.value("role").toString() != QLatin1String("toplevel") || !o.value("mapped").toBool(true))
                continue;
            const QString appId = o.value("app-id").toString();
            if (appId.startsWith(QLatin1String("mux-shell")))
                continue;
            out.append(QVariantMap{{"id", o.value("id").toInt()},
                                   {"title", o.value("title").toString()},
                                   {"appId", appId},
                                   {"minimized", o.value("minimized").toBool()},
                                   {"activated", o.value("activated").toBool()}});
        }
        m_error.clear();
        if (out != m_views) {
            m_views = out;
            emit viewsChanged();
        }
    });
}

void WayfireIpc::focus(int id)
{
    request(QStringLiteral("window-rules/focus-view"), {{"id", id}}, [this](const QJsonDocument &) { refresh(); });
}

void WayfireIpc::setMinimized(int id, bool minimized)
{
    request(QStringLiteral("wm-actions/set-minimized"), {{"view_id", id}, {"state", minimized}},
            [this](const QJsonDocument &) { refresh(); });
}
