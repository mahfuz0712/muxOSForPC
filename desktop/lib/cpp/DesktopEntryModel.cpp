#include "DesktopEntryModel.h"
#include "ProcessLauncher.h"

#include <QDir>
#include <QDirIterator>
#include <QFile>
#include <QFileInfo>
#include <QLocale>
#include <QSet>
#include <QStandardPaths>
#include <algorithm>

namespace Mux {

QStringList DesktopEntryModel::categories()
{
    return {QStringLiteral("Accessories"), QStringLiteral("Development"), QStringLiteral("Graphics"),
            QStringLiteral("Internet"),    QStringLiteral("Multimedia"),  QStringLiteral("Office"),
            QStringLiteral("Settings"),    QStringLiteral("System"),      QStringLiteral("Utilities")};
}

QString DesktopEntryModel::mapCategory(const QStringList &c)
{
    auto has = [&c](const char *k) { return c.contains(QLatin1String(k)); };
    if (has("Development") || has("IDE"))
        return QStringLiteral("Development");
    if (has("Graphics"))
        return QStringLiteral("Graphics");
    if (has("Network") || has("WebBrowser") || has("Email") || has("InstantMessaging"))
        return QStringLiteral("Internet");
    if (has("AudioVideo") || has("Audio") || has("Video") || has("Game"))
        return QStringLiteral("Multimedia");
    if (has("Office"))
        return QStringLiteral("Office");
    if (has("Settings") || has("DesktopSettings") || has("HardwareSettings"))
        return QStringLiteral("Settings");
    if (has("System") || has("Monitor") || has("PackageManager"))
        return QStringLiteral("System");
    if (has("TextEditor") || has("Calculator") || has("Clock") || has("Archiving") || has("FileManager"))
        return QStringLiteral("Accessories");
    return QStringLiteral("Utilities");
}

bool DesktopEntryModel::parseDesktopFile(const QString &path, DesktopEntry &out, const QString &locale)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly | QIODevice::Text))
        return false;

    const QString lang = locale.section(QLatin1Char('.'), 0, 0); // bn_BD
    const QString shortLang = lang.section(QLatin1Char('_'), 0, 0);

    bool inEntry = false;
    QString type, name, localizedName, comment, exec, icon, tryExec, onlyShowIn, notShowIn;
    QStringList cats;
    bool noDisplay = false, hidden = false, terminal = false;

    const QStringList lines = QString::fromUtf8(f.readAll()).split(QLatin1Char('\n'));
    for (const QString &raw : lines) {
        const QString line = raw.trimmed();
        if (line.isEmpty() || line.startsWith(QLatin1Char('#')))
            continue;
        if (line.startsWith(QLatin1Char('['))) {
            inEntry = (line == QLatin1String("[Desktop Entry]"));
            continue;
        }
        if (!inEntry)
            continue;
        const int eq = line.indexOf(QLatin1Char('='));
        if (eq <= 0)
            continue;
        const QString key = line.left(eq).trimmed();
        const QString val = line.mid(eq + 1).trimmed();
        if (key == QLatin1String("Type")) type = val;
        else if (key == QLatin1String("Name")) name = val;
        else if (!lang.isEmpty() && (key == QStringLiteral("Name[%1]").arg(lang) || key == QStringLiteral("Name[%1]").arg(shortLang)))
            localizedName = val;
        else if (key == QLatin1String("Comment")) comment = val;
        else if (key == QLatin1String("Exec")) exec = val;
        else if (key == QLatin1String("Icon")) icon = val;
        else if (key == QLatin1String("TryExec")) tryExec = val;
        else if (key == QLatin1String("NoDisplay")) noDisplay = (val == QLatin1String("true"));
        else if (key == QLatin1String("Hidden")) hidden = (val == QLatin1String("true"));
        else if (key == QLatin1String("Terminal")) terminal = (val == QLatin1String("true"));
        else if (key == QLatin1String("Categories")) cats = val.split(QLatin1Char(';'), Qt::SkipEmptyParts);
        else if (key == QLatin1String("OnlyShowIn")) onlyShowIn = val;
        else if (key == QLatin1String("NotShowIn")) notShowIn = val;
    }

    if (type != QLatin1String("Application") || noDisplay || hidden || exec.isEmpty() || name.isEmpty())
        return false;
    if (!onlyShowIn.isEmpty() && !onlyShowIn.split(QLatin1Char(';')).contains(QStringLiteral("MUX")))
        return false;
    if (notShowIn.split(QLatin1Char(';')).contains(QStringLiteral("MUX")))
        return false;
    if (!tryExec.isEmpty() && QStandardPaths::findExecutable(tryExec).isEmpty() && !QFile::exists(tryExec))
        return false;

    out.id = QFileInfo(path).fileName();
    out.name = localizedName.isEmpty() ? name : localizedName;
    out.comment = comment;
    out.exec = exec;
    out.icon = icon;
    out.terminal = terminal;
    out.category = mapCategory(cats);
    out.keywords = cats.join(QLatin1Char(' '));
    return true;
}

DesktopEntryModel::DesktopEntryModel(QObject *parent)
    : QAbstractListModel(parent)
{
    reload();
}

void DesktopEntryModel::reload()
{
    beginResetModel();
    m_all.clear();
    QSet<QString> seen;
    QStringList dirs = QStandardPaths::standardLocations(QStandardPaths::ApplicationsLocation);
    dirs << QStringLiteral("/var/lib/flatpak/exports/share/applications");
    for (const QString &dir : std::as_const(dirs)) {
        QDirIterator it(dir, {QStringLiteral("*.desktop")}, QDir::Files, QDirIterator::Subdirectories);
        while (it.hasNext()) {
            const QString path = it.next();
            DesktopEntry e;
            if (!parseDesktopFile(path, e, QLocale().name()))
                continue;
            if (seen.contains(e.id))
                continue;
            seen.insert(e.id);
            m_all.append(e);
        }
    }
    std::sort(m_all.begin(), m_all.end(), [](const DesktopEntry &a, const DesktopEntry &b) {
        return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
    });
    m_visible.clear();
    for (int i = 0; i < m_all.size(); ++i)
        m_visible << i;
    endResetModel();
    applyFilter();
}

void DesktopEntryModel::applyFilter()
{
    beginResetModel();
    m_visible.clear();
    const QString needle = m_search.trimmed();
    for (int i = 0; i < m_all.size(); ++i) {
        const DesktopEntry &e = m_all.at(i);
        if (!m_category.isEmpty() && e.category != m_category)
            continue;
        if (!needle.isEmpty()
            && !e.name.contains(needle, Qt::CaseInsensitive)
            && !e.comment.contains(needle, Qt::CaseInsensitive)
            && !e.keywords.contains(needle, Qt::CaseInsensitive))
            continue;
        m_visible << i;
    }
    endResetModel();
    emit filterChanged();
}

void DesktopEntryModel::setSearch(const QString &s)
{
    if (m_search == s)
        return;
    m_search = s;
    applyFilter();
}

void DesktopEntryModel::setCategory(const QString &c)
{
    if (m_category == c)
        return;
    m_category = c;
    applyFilter();
}

int DesktopEntryModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : int(m_visible.size());
}

QVariant DesktopEntryModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_visible.size())
        return {};
    const DesktopEntry &e = m_all.at(m_visible.at(index.row()));
    switch (role) {
    case NameRole: return e.name;
    case IconRole: return e.icon;
    case ExecRole: return e.exec;
    case CommentRole: return e.comment;
    case TerminalRole: return e.terminal;
    case CategoryRole: return e.category;
    case IdRole: return e.id;
    default: return {};
    }
}

QHash<int, QByteArray> DesktopEntryModel::roleNames() const
{
    return {{NameRole, "name"}, {IconRole, "icon"}, {ExecRole, "exec"}, {CommentRole, "comment"},
            {TerminalRole, "terminal"}, {CategoryRole, "category"}, {IdRole, "desktopId"}};
}

bool DesktopEntryModel::launch(int row)
{
    if (row < 0 || row >= m_visible.size())
        return false;
    const DesktopEntry &e = m_all.at(m_visible.at(row));
    const QStringList parts = ProcessLauncher::splitExec(e.exec);
    if (parts.isEmpty())
        return false;
    if (e.terminal)
        return ProcessLauncher::startDetached(QStringLiteral("mux-terminal"), QStringList{QStringLiteral("-e")} + parts);
    return ProcessLauncher::startDetached(parts.first(), parts.mid(1));
}

static QString stem(QString id)
{
    if (id.endsWith(QLatin1String(".desktop")))
        id.chop(8);
    return id.toLower();
}

static int entryIndex(const QList<DesktopEntry> &all, const QString &keyIn)
{
    const QString key = stem(keyIn.trimmed());
    if (key.isEmpty())
        return -1;
    for (int i = 0; i < all.size(); ++i)
        if (stem(all.at(i).id) == key)
            return i;
    for (int i = 0; i < all.size(); ++i) {
        const QStringList parts = ProcessLauncher::splitExec(all.at(i).exec);
        if (!parts.isEmpty() && QFileInfo(parts.first()).fileName().toLower() == key)
            return i;
    }
    for (int i = 0; i < all.size(); ++i)
        if (all.at(i).name.compare(key, Qt::CaseInsensitive) == 0)
            return i;
    for (int i = 0; i < all.size(); ++i)                       // reverse-DNS ids: org.gnome.Foo ↔ app-id "foo"
        if (stem(all.at(i).id).endsWith(QLatin1Char('.') + key))
            return i;
    return -1;
}

QVariantMap DesktopEntryModel::entryFor(const QString &key) const
{
    const int i = entryIndex(m_all, key);
    if (i < 0)
        return {};
    const DesktopEntry &e = m_all.at(i);
    return {{QStringLiteral("desktopId"), e.id}, {QStringLiteral("name"), e.name}, {QStringLiteral("icon"), e.icon},
            {QStringLiteral("exec"), e.exec}, {QStringLiteral("terminal"), e.terminal}};
}

bool DesktopEntryModel::launchById(const QString &desktopId)
{
    const int i = entryIndex(m_all, desktopId);
    if (i < 0)
        return false;
    const DesktopEntry &e = m_all.at(i);
    const QStringList parts = ProcessLauncher::splitExec(e.exec);
    if (parts.isEmpty())
        return false;
    if (e.terminal)
        return ProcessLauncher::startDetached(QStringLiteral("mux-terminal"), QStringList{QStringLiteral("-e")} + parts);
    return ProcessLauncher::startDetached(parts.first(), parts.mid(1));
}

} // namespace Mux
