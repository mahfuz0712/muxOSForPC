#pragma once

#include <QAbstractListModel>
#include <QList>
#include <QVariantMap>
#include <QtQml/qqmlregistration.h>

namespace Mux {

struct DesktopEntry
{
    QString id;       // file name, e.g. org.gnome.Calculator.desktop
    QString name;
    QString comment;
    QString exec;
    QString icon;
    QString category; // one of DesktopEntryModel::categories()
    QString keywords;
    bool terminal = false;
};

/// Applications installed on the system (XDG .desktop files), filterable by text and category.
class DesktopEntryModel : public QAbstractListModel
{
    Q_OBJECT
    QML_ELEMENT
    Q_PROPERTY(QString search READ search WRITE setSearch NOTIFY filterChanged)
    Q_PROPERTY(QString category READ category WRITE setCategory NOTIFY filterChanged)
    Q_PROPERTY(QStringList categories READ categories CONSTANT)
    Q_PROPERTY(int count READ rowCount NOTIFY filterChanged)

public:
    enum Roles { NameRole = Qt::UserRole + 1, IconRole, ExecRole, CommentRole, TerminalRole, CategoryRole, IdRole };

    explicit DesktopEntryModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = {}) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString search() const { return m_search; }
    void setSearch(const QString &s);
    QString category() const { return m_category; }
    void setCategory(const QString &c);
    static QStringList categories();

    Q_INVOKABLE void reload();
    Q_INVOKABLE bool launch(int row);
    /// Entry whose desktop id / executable / name matches `key` (a running window's app-id, or a pinned id).
    Q_INVOKABLE QVariantMap entryFor(const QString &key) const;
    Q_INVOKABLE bool launchById(const QString &desktopId);

    // exposed for unit tests
    static bool parseDesktopFile(const QString &path, DesktopEntry &out, const QString &locale = {});
    static QString mapCategory(const QStringList &xdgCategories);

signals:
    void filterChanged();

private:
    void applyFilter();

    QList<DesktopEntry> m_all;
    QList<int> m_visible;
    QString m_search;
    QString m_category;
};

} // namespace Mux
