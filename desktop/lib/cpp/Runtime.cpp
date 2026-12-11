#include "Runtime.h"
#include "IconProvider.h"

#include <QCoreApplication>
#include <QDir>
#include <QFileInfo>
#include <QGuiApplication>
#include <QIcon>
#include <QQmlApplicationEngine>
#include <QStandardPaths>
#include <QtQuickControls2/QQuickStyle>

namespace Mux {

QStringList dataDirs()
{
    QStringList dirs;
    const QString dev = qEnvironmentVariable("MUX_DATA_DIR");
    if (!dev.isEmpty())
        dirs << dev;
    dirs << QStandardPaths::writableLocation(QStandardPaths::GenericDataLocation) + QStringLiteral("/mux")
         << QStringLiteral("/etc/mux")
         << QStringLiteral("/usr/local/share/mux")
         << QStringLiteral("/usr/share/mux");
    return dirs;
}

void initEngine(QQmlEngine &engine)
{
    engine.addImageProvider(QStringLiteral("icon"), new IconProvider);

    // Make the bundled MUX icon theme discoverable, also when running from a build tree.
    // Without a platform theme (eglfs, no desktop session) Qt only searches ":/icons",
    // so add the standard XDG data dirs ourselves.
    QStringList paths = QIcon::themeSearchPaths();
    const QStringList std = QStandardPaths::standardLocations(QStandardPaths::GenericDataLocation)
        + QStringList{QStringLiteral("/usr/local/share"), QStringLiteral("/usr/share")};
    for (const QString &d : std) {
        const QString icons = d + QStringLiteral("/icons");
        if (QFileInfo::exists(icons) && !paths.contains(icons))
            paths.append(icons);
    }
    for (const QString &d : dataDirs()) {
        const QString icons = d + QStringLiteral("/icons");
        if (QFileInfo::exists(icons + QStringLiteral("/mux/index.theme")) && !paths.contains(icons))
            paths.prepend(icons);
    }
    QIcon::setThemeSearchPaths(paths);
    QIcon::setFallbackThemeName(QStringLiteral("hicolor"));
    for (const QString &p : std::as_const(paths)) {
        if (QFileInfo::exists(p + QStringLiteral("/mux/index.theme"))) {
            QIcon::setThemeName(QStringLiteral("mux"));
            break;
        }
    }
}

int runApp(int &argc, char **argv, const QString &appName, const char *moduleUri, const char *typeName)
{
    QGuiApplication app(argc, argv);
    app.setApplicationName(appName);
    app.setApplicationVersion(QStringLiteral(MUX_VERSION));
    app.setOrganizationName(QStringLiteral("muxOS"));
    app.setDesktopFileName(appName);
    QQuickStyle::setStyle(QStringLiteral("Basic"));

    QQmlApplicationEngine engine;
    initEngine(engine);
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed, &app,
                     [] { QCoreApplication::exit(1); }, Qt::QueuedConnection);
    engine.loadFromModule(QString::fromLatin1(moduleUri), QString::fromLatin1(typeName));
    return app.exec();
}

} // namespace Mux
