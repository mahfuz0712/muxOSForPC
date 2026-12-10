#pragma once

#include <QString>
#include <QStringList>

class QQmlEngine;

namespace Mux {

/// Directories that may hold muxOS data (lockscreens, wallpapers, icons), highest priority first.
/// MUX_DATA_DIR (development) -> ~/.local/share/mux -> /etc/mux -> /usr/local/share/mux -> /usr/share/mux
QStringList dataDirs();

/// Registers the icon image provider and selects the MUX icon theme.
void initEngine(QQmlEngine &engine);

/// Boilerplate for every muxOS Qt Quick application:
/// creates QGuiApplication, selects the Basic controls style, loads <moduleUri>/<typeName>.
int runApp(int &argc, char **argv, const QString &appName, const char *moduleUri, const char *typeName);

} // namespace Mux
