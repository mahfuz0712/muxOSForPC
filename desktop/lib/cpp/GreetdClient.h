#pragma once

#include <QByteArray>
#include <QJsonObject>
#include <QLocalSocket>
#include <QObject>

namespace Mux {

/// Minimal greetd IPC client (length-prefixed JSON over $GREETD_SOCK).
/// Flow: create_session -> auth_message(secret) -> password -> success -> start_session -> success.
class GreetdClient : public QObject
{
    Q_OBJECT

public:
    explicit GreetdClient(QObject *parent = nullptr);

    void login(const QString &user, const QString &password);

signals:
    void success();            // session was accepted; the greeter should exit now
    void failure(const QString &message);

private:
    enum class State { Idle, Authenticating, Started, Cancelling };

    void send(const QJsonObject &obj);
    void onReadyRead();
    void handle(const QJsonObject &obj);
    void cancel();
    void clearPassword();

    QLocalSocket m_sock;
    QByteArray m_buf;
    QString m_password;
    bool m_passwordSent = false;
    State m_state = State::Idle;
};

} // namespace Mux
