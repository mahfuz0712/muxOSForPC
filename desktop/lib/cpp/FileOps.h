#pragma once

#include <QObject>
#include <QStringList>
#include <QUrl>
#include <QtQml/qqmlregistration.h>

namespace Mux {

/// File helpers shared by the shell (desktop menu) and the file manager / notepad.
class FileOps : public QObject
{
    Q_OBJECT
    QML_ELEMENT
    QML_SINGLETON
    Q_PROPERTY(bool hasClipboard READ hasClipboard NOTIFY clipboardChanged)

public:
    explicit FileOps(QObject *parent = nullptr);

    bool hasClipboard() const;

    Q_INVOKABLE QString homePath() const;
    Q_INVOKABLE QString runtimeDir() const;
    Q_INVOKABLE QString desktopPath() const;
    Q_INVOKABLE QString trashPath() const;
    Q_INVOKABLE QString urlToPath(const QUrl &url) const;
    Q_INVOKABLE QUrl pathToUrl(const QString &path) const;
    Q_INVOKABLE bool exists(const QString &path) const;
    Q_INVOKABLE bool isDir(const QString &path) const;
    Q_INVOKABLE QString baseName(const QString &path) const;
    Q_INVOKABLE QString parentPath(const QString &path) const;
    Q_INVOKABLE QString humanSize(qint64 bytes) const;

    Q_INVOKABLE QString readText(const QString &path) const;
    Q_INVOKABLE bool writeText(const QString &path, const QString &text) const;

    Q_INVOKABLE QString createFolder(const QString &parentDir, const QString &name = {}) const;
    Q_INVOKABLE QString createTextFile(const QString &parentDir, const QString &name = {}) const;
    Q_INVOKABLE bool rename(const QString &path, const QString &newName) const;
    Q_INVOKABLE bool moveToTrash(const QString &path) const;

    Q_INVOKABLE void copy(const QStringList &paths);
    Q_INVOKABLE void cut(const QStringList &paths);
    Q_INVOKABLE int paste(const QString &destDir);

    Q_INVOKABLE bool openExternally(const QString &path) const;
    /// Copies `src` into `destDir` (created if needed); returns the new path or "".
    Q_INVOKABLE QString importFile(const QString &src, const QString &destDir) const;
    /// Absolute paths of files in `dir` matching the glob `filters` (sorted by name).
    Q_INVOKABLE QStringList listFiles(const QString &dir, const QStringList &filters) const;

    static QString uniquePath(const QString &dir, const QString &name);
    static bool copyRecursively(const QString &src, const QString &dst);

signals:
    void clipboardChanged();

private:
    void setClipboard(const QStringList &paths, bool cut);
};

} // namespace Mux
