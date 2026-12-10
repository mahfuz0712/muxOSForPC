#include "Runtime.h"

int main(int argc, char **argv)
{
    return Mux::runApp(argc, argv, QStringLiteral("mux-files"), "MuxFiles", "Main");
}
