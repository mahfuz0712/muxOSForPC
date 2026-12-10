#include "GreetdClient.h"

#include <QJsonArray>
#include <QJsonDocument>
#include <cstring>

namespace Mux {

GreetdClient::GreetdClient(QObject *parent)
    : QObject(parent)
{
    connect(&m_sock, &QLocalSocket::readyRead, this, &GreetdClient::onReadyRead);
}

void GreetdClient::clearPassword()
{
    m_password.fill(QLatin1Char('\0'));
    m_password.clear();
}

void GreetdClient::login(const QString &user, const QString &password)
{
    m_password = password;
    m_passwordSent = false;
    m_state = State::Authenticating;
    m_buf.clear();

    if (m_sock.state() != QLocalSocket::ConnectedState) {
        m_sock.connectToServer(qEnvironmentVariable("GREETD_SOCK"));
        if (!m_sock.waitForConnected(2000)) {
            clearPassword();
            m_state = State::Idle;
            emit failure(tr("Cannot reach the login service"));
            return;
        }
    }
    send({{QStringLiteral("type"), QStringLiteral("create_session")}, {QStringLiteral("username"), user}});
}

void GreetdClient::send(const QJsonObject &obj)
{
    const QByteArray body = QJsonDocument(obj).toJson(QJsonDocument::Compact);
    const quint32 len = quint32(body.size());
    QByteArray frame(reinterpret_cast<const char *>(&len), sizeof(len)); // greetd uses native endianness
    frame += body;
    m_sock.write(frame);
    m_sock.flush();
}

void GreetdClient::cancel()
{
    m_state = State::Cancelling;
    send({{QStringLiteral("type"), QStringLiteral("cancel_session")}});
}

void GreetdClient::onReadyRead()
{
    m_buf += m_sock.readAll();
    while (m_buf.size() >= 4) {
        quint32 len = 0;
        std::memcpy(&len, m_buf.constData(), sizeof(len));
        if (quint32(m_buf.size()) < 4 + len)
            return;
        const QByteArray body = m_buf.mid(4, int(len));
        m_buf.remove(0, int(4 + len));
        handle(QJsonDocument::fromJson(body).object());
    }
}

void GreetdClient::handle(const QJsonObject &o)
{
    const QString type = o.value(QStringLiteral("type")).toString();

    if (type == QLatin1String("auth_message")) {
        const QString mt = o.value(QStringLiteral("auth_message_type")).toString();
        if (mt == QLatin1String("secret") || mt == QLatin1String("visible")) {
            if (m_passwordSent) { // second prompt (2FA etc.) is not supported yet
                clearPassword();
                cancel();
                emit failure(tr("Additional authentication steps are not supported"));
                return;
            }
            m_passwordSent = true;
            send({{QStringLiteral("type"), QStringLiteral("post_auth_message_response")},
                  {QStringLiteral("response"), m_password}});
            clearPassword();
        } else {
            send({{QStringLiteral("type"), QStringLiteral("post_auth_message_response")},
                  {QStringLiteral("response"), QJsonValue::Null}});
        }
        return;
    }

    if (type == QLatin1String("success")) {
        switch (m_state) {
        case State::Authenticating: {
            m_state = State::Started;
            QJsonObject start{{QStringLiteral("type"), QStringLiteral("start_session")},
                              {QStringLiteral("cmd"), QJsonArray{QStringLiteral("/usr/bin/mux-session")}},
                              {QStringLiteral("env"), QJsonArray{}}};
            send(start);
            break;
        }
        case State::Started:
            m_state = State::Idle;
            emit success();
            break;
        case State::Cancelling:
            m_state = State::Idle;
            break;
        case State::Idle:
            break;
        }
        return;
    }

    if (type == QLatin1String("error")) {
        clearPassword();
        const QString kind = o.value(QStringLiteral("error_type")).toString();
        const bool authError = (kind == QLatin1String("auth_error"));
        if (m_state != State::Cancelling)
            cancel();
        emit failure(authError ? tr("Incorrect password")
                               : o.value(QStringLiteral("description")).toString());
    }
}

} // namespace Mux
