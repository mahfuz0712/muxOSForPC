#include "LockSession.h"
#include "GreetdClient.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QJSEngine>
#include <QQmlEngine>
#include <QThread>

#include <cstdlib>
#include <cstring>
#include <pwd.h>
#include <security/pam_appl.h>
#include <unistd.h>

namespace Mux {

static bool s_greeterMode = false;

namespace {

int pamConversation(int numMsg, const pam_message **msg, pam_response **resp, void *appData)
{
    const auto *password = static_cast<const QByteArray *>(appData);
    *resp = static_cast<pam_response *>(calloc(size_t(numMsg), sizeof(pam_response)));
    if (!*resp)
        return PAM_BUF_ERR;
    for (int i = 0; i < numMsg; ++i) {
        if (msg[i]->msg_style == PAM_PROMPT_ECHO_OFF || msg[i]->msg_style == PAM_PROMPT_ECHO_ON)
            (*resp)[i].resp = strdup(password->constData());
    }
    return PAM_SUCCESS;
}

} // namespace

LockSession::LockSession(QObject *parent)
    : QObject(parent)
{
    if (s_greeterMode) {
        setObjectName(QStringLiteral("greeter"));
        setpwent();
        while (const passwd *pw = getpwent()) {
            const QString shell = QString::fromLocal8Bit(pw->pw_shell);
            if (pw->pw_uid >= 1000 && pw->pw_uid < 60000
                && !shell.endsWith(QStringLiteral("nologin")) && !shell.endsWith(QStringLiteral("/false")))
                m_users << QString::fromLocal8Bit(pw->pw_name);
        }
        endpwent();
        m_users.sort();
        m_greetd = new GreetdClient(this);
        connect(m_greetd, &GreetdClient::success, this, [this] { finish(true, {}); });
        connect(m_greetd, &GreetdClient::failure, this, [this](const QString &m) { finish(false, m); });
        loadUser(m_users.value(0));
    } else {
        const passwd *pw = getpwuid(getuid());
        const QString name = pw ? QString::fromLocal8Bit(pw->pw_name) : qEnvironmentVariable("USER");
        m_users << name;
        loadUser(name);
    }
}

LockSession *LockSession::instance()
{
    static LockSession *inst = new LockSession(QCoreApplication::instance());
    return inst;
}

LockSession *LockSession::create(QQmlEngine *, QJSEngine *)
{
    QJSEngine::setObjectOwnership(instance(), QJSEngine::CppOwnership);
    return instance();
}

void LockSession::setGreeterMode(bool on) { s_greeterMode = on; }
bool LockSession::greeterMode() const { return s_greeterMode; }

void LockSession::loadUser(const QString &name)
{
    m_user = name;
    m_fullName = name;
    m_avatar = QUrl();
    if (const passwd *pw = getpwnam(name.toLocal8Bit().constData())) {
        const QString gecos = QString::fromLocal8Bit(pw->pw_gecos).section(QLatin1Char(','), 0, 0);
        if (!gecos.isEmpty())
            m_fullName = gecos;
        const QString home = QString::fromLocal8Bit(pw->pw_dir);
        const QStringList candidates = {QStringLiteral("/var/lib/AccountsService/icons/") + name, home + QStringLiteral("/.face")};
        for (const QString &c : candidates) {
            if (QFileInfo(c).isFile() && QFileInfo(c).isReadable()) {
                m_avatar = QUrl::fromLocalFile(c);
                break;
            }
        }
    }
    emit userChanged();
}

void LockSession::selectUser(const QString &name)
{
    if (m_users.contains(name) && name != m_user)
        loadUser(name);
}

void LockSession::cycleUser()
{
    if (m_users.size() < 2)
        return;
    const int i = m_users.indexOf(m_user);
    loadUser(m_users.at((i + 1) % m_users.size()));
}

void LockSession::setBusy(bool b)
{
    if (m_busy == b)
        return;
    m_busy = b;
    emit busyChanged();
}

void LockSession::finish(bool ok, const QString &message)
{
    setBusy(false);
    if (ok)
        emit succeeded();
    else
        emit failed(message.isEmpty() ? tr("Authentication failed") : message);
}

bool LockSession::pamAuthenticate(const QString &user, QByteArray password)
{
    pam_handle_t *handle = nullptr;
    pam_conv conv{pamConversation, &password};
    bool ok = false;
    if (pam_start("mux-lock", user.toLocal8Bit().constData(), &conv, &handle) == PAM_SUCCESS) {
        ok = pam_authenticate(handle, 0) == PAM_SUCCESS && pam_acct_mgmt(handle, 0) == PAM_SUCCESS;
        pam_end(handle, ok ? PAM_SUCCESS : PAM_AUTH_ERR);
    }
    password.fill('\0');
    return ok;
}

void LockSession::authenticate(const QString &password)
{
    if (m_busy || password.isEmpty())
        return;
    setBusy(true);

    if (s_greeterMode) {
        m_greetd->login(m_user, password);
        return;
    }

    const QString user = m_user;
    const QByteArray pw = password.toUtf8();
    QThread *t = QThread::create([this, user, pw] {
        const bool ok = pamAuthenticate(user, pw);
        QMetaObject::invokeMethod(this, [this, ok] {
            finish(ok, ok ? QString() : tr("Incorrect password"));
        }, Qt::QueuedConnection);
    });
    connect(t, &QThread::finished, t, &QObject::deleteLater);
    t->start();
}

} // namespace Mux
