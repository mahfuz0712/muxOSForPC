#include "FileOps.h"
#include "ProcessLauncher.h"

#include <QClipboard>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QMimeData>
#include <QSaveFile>
#include <QStandardPaths>

namespace Mux {

static const QString kGnomeFormat = QStringLiteral("x-special/gnome-copied-files");

FileOps::FileOps(QObject *parent)
    : QObject(parent)
{
    if (auto *cb = QGuiApplication::clipboard())
        connect(cb, &QClipboard::dataChanged, this, &FileOps::clipboardChanged);
}

bool FileOps::hasClipboard() const
{
    auto *cb = QGuiApplication::clipboard();
    if (!cb || !cb->mimeData())
        return false;
    return cb->mimeData()->hasFormat(kGnomeFormat) || cb->mimeData()->hasUrls();
}

QString FileOps::homePath() const { return QDir::homePath(); }
QString FileOps::runtimeDir() const { return qEnvironmentVariable("XDG_RUNTIME_DIR"); }

QString FileOps::desktopPath() const
{
    const QString d = QStandardPaths::writableLocation(QStandardPaths::DesktopLocation);
    return d.isEmpty() ? QDir::homePath() : d;
}

QString FileOps::trashPath() const
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/Trash/files");
}

QString FileOps::urlToPath(const QUrl &url) const { return url.isLocalFile() ? url.toLocalFile() : url.toString(); }
QUrl FileOps::pathToUrl(const QString &path) const { return QUrl::fromLocalFile(path); }
bool FileOps::exists(const QString &path) const { return QFileInfo::exists(path); }
bool FileOps::isDir(const QString &path) const { return QFileInfo(path).isDir(); }
QString FileOps::baseName(const QString &path) const { return QFileInfo(path).fileName(); }
QString FileOps::parentPath(const QString &path) const { return QFileInfo(path).absoluteDir().absolutePath(); }

QString FileOps::humanSize(qint64 b) const
{
    const char *units[] = {"B", "KiB", "MiB", "GiB", "TiB"};
    double v = double(b);
    int u = 0;
    while (v >= 1024.0 && u < 4) {
        v /= 1024.0;
        ++u;
    }
    return u == 0 ? QStringLiteral("%1 B").arg(b) : QStringLiteral("%1 %2").arg(v, 0, 'f', 1).arg(QLatin1String(units[u]));
}

QString FileOps::readText(const QString &path) const
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly))
        return {};
    return QString::fromUtf8(f.readAll());
}

bool FileOps::writeText(const QString &path, const QString &text) const
{
    QSaveFile f(path);
    if (!f.open(QIODevice::WriteOnly))
        return false;
    f.write(text.toUtf8());
    return f.commit();
}

QString FileOps::uniquePath(const QString &dir, const QString &name)
{
    QString candidate = QDir(dir).filePath(name);
    if (!QFileInfo::exists(candidate))
        return candidate;
    const QFileInfo fi(name);
    const QString base = fi.completeBaseName();
    const QString suffix = fi.suffix().isEmpty() ? QString() : QLatin1Char('.') + fi.suffix();
    for (int i = 2; i < 10000; ++i) {
        candidate = QDir(dir).filePath(QStringLiteral("%1 (%2)%3").arg(base).arg(i).arg(suffix));
        if (!QFileInfo::exists(candidate))
            return candidate;
    }
    return {};
}

QString FileOps::createFolder(const QString &parentDir, const QString &name) const
{
    const QString target = uniquePath(parentDir, name.isEmpty() ? tr("New Folder") : name);
    return (!target.isEmpty() && QDir().mkdir(target)) ? target : QString();
}

QString FileOps::createTextFile(const QString &parentDir, const QString &name) const
{
    const QString target = uniquePath(parentDir, name.isEmpty() ? tr("New Document.txt") : name);
    if (target.isEmpty())
        return {};
    QFile f(target);
    return f.open(QIODevice::WriteOnly) ? target : QString();
}

bool FileOps::rename(const QString &path, const QString &newName) const
{
    if (newName.isEmpty() || newName.contains(QLatin1Char('/')))
        return false;
    const QFileInfo fi(path);
    return QFile::rename(path, fi.absoluteDir().filePath(newName));
}

bool FileOps::moveToTrash(const QString &path) const { return QFile::moveToTrash(path); }

bool FileOps::copyRecursively(const QString &src, const QString &dst)
{
    const QFileInfo fi(src);
    if (fi.isDir() && !fi.isSymLink()) {
        if (!QDir().mkpath(dst))
            return false;
        const auto entries = QDir(src).entryList(QDir::AllEntries | QDir::NoDotAndDotDot | QDir::Hidden | QDir::System);
        for (const QString &e : entries) {
            if (!copyRecursively(src + QLatin1Char('/') + e, dst + QLatin1Char('/') + e))
                return false;
        }
        return true;
    }
    return QFile::copy(src, dst);
}

void FileOps::setClipboard(const QStringList &paths, bool cut)
{
    auto *cb = QGuiApplication::clipboard();
    if (!cb || paths.isEmpty())
        return;
    auto *mime = new QMimeData;
    QList<QUrl> urls;
    QByteArray gnome = cut ? "cut" : "copy";
    for (const QString &p : paths) {
        const QUrl u = QUrl::fromLocalFile(p);
        urls << u;
        gnome += '\n' + u.toEncoded();
    }
    mime->setUrls(urls);
    mime->setData(kGnomeFormat, gnome);
    cb->setMimeData(mime);
}

void FileOps::copy(const QStringList &paths) { setClipboard(paths, false); }
void FileOps::cut(const QStringList &paths) { setClipboard(paths, true); }

int FileOps::paste(const QString &destDir)
{
    auto *cb = QGuiApplication::clipboard();
    if (!cb || !cb->mimeData())
        return 0;
    const QMimeData *mime = cb->mimeData();
    bool isCut = false;
    QStringList sources;
    if (mime->hasFormat(kGnomeFormat)) {
        const QList<QByteArray> lines = mime->data(kGnomeFormat).split('\n');
        if (!lines.isEmpty())
            isCut = (lines.first().trimmed() == "cut");
        for (int i = 1; i < lines.size(); ++i) {
            const QUrl u = QUrl::fromEncoded(lines.at(i).trimmed());
            if (u.isLocalFile())
                sources << u.toLocalFile();
        }
    } else if (mime->hasUrls()) {
        for (const QUrl &u : mime->urls()) {
            if (u.isLocalFile())
                sources << u.toLocalFile();
        }
    }

    int done = 0;
    for (const QString &src : std::as_const(sources)) {
        const QString target = uniquePath(destDir, QFileInfo(src).fileName());
        if (target.isEmpty() || target == src)
            continue;
        bool ok;
        if (isCut) {
            ok = QFile::rename(src, target);
            if (!ok && copyRecursively(src, target)) {
                if (QFileInfo(src).isDir())
                    ok = QDir(src).removeRecursively();
                else
                    ok = QFile::remove(src);
            }
        } else {
            ok = copyRecursively(src, target);
        }
        if (ok)
            ++done;
    }
    if (isCut && done > 0)
        cb->clear();
    return done;
}

bool FileOps::openExternally(const QString &path) const
{
    return ProcessLauncher::startDetached(QStringLiteral("xdg-open"), {path});
}

QString FileOps::importFile(const QString &src, const QString &destDir) const
{
    if (!QFileInfo(src).isFile() || !QDir().mkpath(destDir))
        return {};
    const QString target = uniquePath(destDir, QFileInfo(src).fileName());
    return (!target.isEmpty() && QFile::copy(src, target)) ? target : QString();
}

QStringList FileOps::listFiles(const QString &dir, const QStringList &filters) const
{
    QStringList out;
    const QDir d(dir);
    const auto names = d.entryList(filters, QDir::Files | QDir::Readable, QDir::Name | QDir::IgnoreCase);
    for (const QString &n : names)
        out << d.filePath(n);
    return out;
}

} // namespace Mux
