#pragma once

#include <QObject>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Static facts about this machine for the Settings "About" page.
class SystemInfo : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(QString osName READ osName CONSTANT)
    Q_PROPERTY(QString baseDistro READ baseDistro CONSTANT)
    Q_PROPERTY(QString kernel READ kernel CONSTANT)
    Q_PROPERTY(QString cpu READ cpu CONSTANT)
    Q_PROPERTY(QString memory READ memory CONSTANT)
    Q_PROPERTY(QString hostname READ hostname CONSTANT)
    Q_PROPERTY(QString userName READ userName CONSTANT)
    Q_PROPERTY(QString architecture READ architecture CONSTANT)
    Q_PROPERTY(bool liveSession READ liveSession CONSTANT)

public:
    explicit SystemInfo(QObject *parent = nullptr);

    QString osName() const { return m_osName; }
    QString baseDistro() const { return m_base; }
    QString kernel() const;
    QString cpu() const { return m_cpu; }
    QString memory() const { return m_memory; }
    QString hostname() const;
    QString userName() const;
    QString architecture() const;
    bool liveSession() const;
    /// True when `program` is found in PATH.
    Q_INVOKABLE bool hasProgram(const QString &program) const;

private:
    QString m_osName;
    QString m_base;
    QString m_cpu;
    QString m_memory;
};

} // namespace Mux
