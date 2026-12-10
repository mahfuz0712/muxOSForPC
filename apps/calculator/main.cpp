#include "Runtime.h"

int main(int argc, char **argv)
{
    return Mux::runApp(argc, argv, QStringLiteral("mux-calculator"), "MuxCalculator", "Main");
}
