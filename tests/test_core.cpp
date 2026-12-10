// Unit tests for the pure-logic parts of the Mux library.
#include <QtTest>

#include "DesktopEntryModel.h"
#include "FileOps.h"
#include "ProcessLauncher.h"
#include "QuickSettings.h"

using namespace Mux;

class CoreTest : public QObject
{
    Q_OBJECT
private slots:
    void splitExecRemovesFieldCodes()
    {
        QCOMPARE(ProcessLauncher::splitExec("firefox --new-window %u"), (QStringList{"firefox", "--new-window"}));
        QCOMPARE(ProcessLauncher::splitExec("mux-files %f"), (QStringList{"mux-files"}));
    }
    void splitExecHandlesQuotes()
    {
        QCOMPARE(ProcessLauncher::splitExec("sh -c \"echo hi there\""), (QStringList{"sh", "-c", "echo hi there"}));
    }
    void mapCategory()
    {
        QCOMPARE(DesktopEntryModel::mapCategory({"Network", "WebBrowser"}), QString("Internet"));
        QCOMPARE(DesktopEntryModel::mapCategory({"Utility", "TextEditor"}), QString("Accessories"));
        QCOMPARE(DesktopEntryModel::mapCategory({"Foo"}), QString("Utilities"));
    }
    void parseDesktopFile()
    {
        QTemporaryDir dir;
        QFile f(dir.filePath("demo.desktop"));
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write("[Desktop Entry]\nType=Application\nName=Demo\nName[bn]=Demo-bn\nExec=demo %U\n"
                "Icon=demo\nCategories=Graphics;\nTerminal=false\n");
        f.close();
        DesktopEntry e;
        QVERIFY(DesktopEntryModel::parseDesktopFile(f.fileName(), e));
        QCOMPARE(e.name, QString("Demo"));
        QCOMPARE(e.category, QString("Graphics"));
        QVERIFY(!e.terminal);
    }
    void parseDesktopFileSkipsHidden()
    {
        QTemporaryDir dir;
        QFile f(dir.filePath("hidden.desktop"));
        QVERIFY(f.open(QIODevice::WriteOnly));
        f.write("[Desktop Entry]\nType=Application\nName=Hidden\nExec=x\nNoDisplay=true\n");
        f.close();
        DesktopEntry e;
        QVERIFY(!DesktopEntryModel::parseDesktopFile(f.fileName(), e));
    }
    void uniquePathAddsCounter()
    {
        QTemporaryDir dir;
        QFile(dir.filePath("a.txt")).open(QIODevice::WriteOnly);
        QCOMPARE(FileOps::uniquePath(dir.path(), "b.txt"), dir.filePath("b.txt"));
        QCOMPARE(FileOps::uniquePath(dir.path(), "a.txt"), dir.filePath("a (2).txt"));
    }
    // Quick Settings must degrade gracefully when NetworkManager/BlueZ/etc. are missing (CI containers).
    void quickSettingsInvariants()
    {
        QuickSettings q;
        if (!q.wifiAvailable()) {
            QVERIFY(!q.wifiEnabled());
            QCOMPARE(q.wifiStatus(), QString("Unavailable"));
        }
        if (!q.bluetoothAvailable())
            QVERIFY(!q.bluetoothEnabled());
        if (!q.wifiAvailable() && !q.bluetoothAvailable())
            QVERIFY(!q.airplaneAvailable() && !q.airplane());
        if (!q.brightnessAvailable())
            QCOMPARE(q.brightness(), 0);
        if (!q.powerSaverAvailable())
            QVERIFY(!q.powerSaver());
        // Writes only when the device is absent: they must be harmless no-ops. (Never touch real hardware in tests.)
        if (!q.brightnessAvailable()) q.setBrightness(50);
        if (!q.wifiAvailable()) q.setWifiEnabled(true);
        if (!q.bluetoothAvailable()) q.setBluetoothEnabled(true);
        if (!q.powerSaverAvailable()) q.setPowerSaver(true);
    }
};

QTEST_MAIN(CoreTest)
#include "test_core.moc"
