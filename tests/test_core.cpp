// Unit tests for the pure-logic parts of the Mux library.
#include <QGuiApplication>
#include <QtTest>

#include "DesktopEntryModel.h"
#include "FileOps.h"
#include "ProcessLauncher.h"
#include "QuickSettings.h"
#include "SystemMonitor.h"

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


class MonitorTest : public QObject
{
    Q_OBJECT
private slots:
    void cpuLine()
    {
        quint64 busy = 0, total = 0;
        QVERIFY(Mux::SystemMonitor::parseCpuLine("cpu  100 0 50 800 50 0 0 0 0 0", busy, total));
        QCOMPARE(total, quint64(1000));
        QCOMPARE(busy, quint64(150));
        QVERIFY(!Mux::SystemMonitor::parseCpuLine("cpu0 1 2 3", busy, total));
    }
    void meminfo()
    {
        int used = 0, tot = 0;
        QVERIFY(Mux::SystemMonitor::parseMeminfo("MemTotal: 4096000 kB\nMemFree: 1 kB\nMemAvailable: 2048000 kB\n", used, tot));
        QCOMPARE(tot, 4000);
        QCOMPARE(used, 2000);
    }
};

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    int rc = 0;
    { CoreTest t; rc |= QTest::qExec(&t, argc, argv); }
    { MonitorTest t; rc |= QTest::qExec(&t, argc, argv); }
    return rc;
}
#include "test_core.moc"
