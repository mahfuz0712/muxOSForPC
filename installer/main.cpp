#include "Runtime.h"
#include "InstallerBackend.h"

#include <QtQml/qqml.h>

int main(int argc, char **argv)
{
    qmlRegisterType<InstallerBackend>("MuxInstaller", 1, 0, "InstallerBackend");
    return Mux::runApp(argc, argv, QStringLiteral("mux-installer"), "MuxInstaller", "Main");
}
