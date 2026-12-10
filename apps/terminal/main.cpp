#include "Runtime.h"
#include "TerminalItem.h"

#include <QtQml/qqmlregistration.h>

int main(int argc, char **argv)
{
    qmlRegisterType<TerminalItem>("MuxTerminal", 1, 0, "TerminalItem");
    return Mux::runApp(argc, argv, QStringLiteral("mux-terminal"), "MuxTerminal", "Main");
}
