mux_add_app(mux-settings
    URI MuxSettings
    MAIN main.cpp
    QML_FILES
        qml/Main.qml
        qml/SettingRow.qml
        qml/LogBox.qml
        qml/pages/AppearancePage.qml
        qml/pages/SoundPage.qml
        qml/pages/PowerPage.qml
        qml/pages/BatteryPage.qml
        qml/pages/DockPage.qml
        qml/pages/AboutPage.qml
        qml/pages/DisplayPage.qml
        qml/pages/NetworkPage.qml
        qml/pages/BluetoothPage.qml
        qml/pages/InputPage.qml
        qml/pages/DevicesPage.qml
        qml/pages/SoftwarePage.qml
        qml/pages/AccountPage.qml
    DESKTOP_FILE mux-settings.desktop
)

install(PROGRAMS helper/mux-system-helper DESTINATION ${CMAKE_INSTALL_BINDIR})
install(FILES data/org.muxos.system-helper.policy DESTINATION ${CMAKE_INSTALL_DATADIR}/polkit-1/actions)
