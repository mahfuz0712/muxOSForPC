mux_add_app(mux-settings
    URI MuxSettings
    MAIN main.cpp
    QML_FILES
        qml/Main.qml
        qml/SettingRow.qml
        qml/pages/AppearancePage.qml
        qml/pages/SoundPage.qml
        qml/pages/PowerPage.qml
        qml/pages/AboutPage.qml
    DESKTOP_FILE mux-settings.desktop
)
