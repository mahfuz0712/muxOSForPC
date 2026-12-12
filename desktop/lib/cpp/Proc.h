#pragma once

#include <QObject>
#include <QProcess>
#include <QStringList>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// Runs one external program asynchronously from QML and reports its output.
///   Proc { id: p; onFinished: (code, out, err) => ... }   p.run("nmcli", ["-t", "dev"])
/// `line` is emitted for every complete stdout line while the program runs (used for progress output).
class Proc : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(bool running READ running NOTIFY runningChanged)

public:
    explicit Proc(QObject *parent = nullptr);
    ~Proc() override;

    bool running() const { return m_p.state() != QProcess::NotRunning; }

    /// Starts the program (LC_ALL=C so output can be parsed). Returns false if one is already running.
    Q_INVOKABLE bool run(const QString &program, const QStringList &args = {});
    Q_INVOKABLE void kill();

signals:
    void runningChanged();
    void line(const QString &text);
    void finished(int exitCode, const QString &out, const QString &err);

private:
    QProcess m_p;
    QByteArray m_out, m_err, m_lineBuf;
    bool m_failed = false;
};

} // namespace Mux
