// WayfireIpc - talks to Wayfire's JSON IPC socket ($WAYFIRE_SOCKET, plugins ipc + ipc-rules) to list,
// focus and minimize windows for the panel's task tabs.
#pragma once
#include <QJsonObject>
#include <QObject>
#include <QQmlEngine>
#include <QVariantList>
#include <functional>

class WayfireIpc : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QVariantList views READ views NOTIFY viewsChanged)
    Q_PROPERTY(QString lastError READ lastError NOTIFY viewsChanged)
public:
    explicit WayfireIpc(QObject *parent = nullptr);
    QVariantList views() const { return m_views; }
    QString lastError() const { return m_error; }

    Q_INVOKABLE void refresh();
    Q_INVOKABLE void focus(int id);
    Q_INVOKABLE void setMinimized(int id, bool minimized);

signals:
    void viewsChanged();

private:
    void request(const QString &method, const QJsonObject &data, std::function<void(const QJsonDocument &)> cb = {});
    QVariantList m_views;
    QString m_error;
};
