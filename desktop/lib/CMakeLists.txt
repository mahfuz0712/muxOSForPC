find_path(PAM_INCLUDE_DIR security/pam_appl.h REQUIRED)
find_library(PAM_LIBRARY NAMES pam REQUIRED)

# Theme.qml is a QML singleton; the property must be set before the module is created.
set_source_files_properties(qml/Theme.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)

set(MUX_ICONS
    qml/icons/accounts.svg   qml/icons/apps.svg       qml/icons/arrow-left.svg
    qml/icons/arrow-right.svg qml/icons/arrow-up.svg  qml/icons/battery.svg
    qml/icons/battery-charging.svg qml/icons/bell.svg qml/icons/calculator.svg qml/icons/camera.svg qml/icons/check.svg
    qml/icons/chevron-down.svg qml/icons/chevron-right.svg qml/icons/close.svg
    qml/icons/code.svg       qml/icons/computer.svg   qml/icons/cube.svg
    qml/icons/display.svg    qml/icons/document.svg   qml/icons/file.svg
    qml/icons/folder.svg     qml/icons/globe.svg      qml/icons/home.svg
    qml/icons/info.svg       qml/icons/keyboard.svg   qml/icons/lock.svg
    qml/icons/maximize.svg   qml/icons/minimize.svg   qml/icons/moon.svg qml/icons/multitask.svg
    qml/icons/paste.svg      qml/icons/palette.svg    qml/icons/play.svg
    qml/icons/plus.svg       qml/icons/power.svg      qml/icons/refresh.svg
    qml/icons/restore.svg    qml/icons/search.svg     qml/icons/settings.svg
    qml/icons/shield.svg     qml/icons/sound.svg      qml/icons/store.svg
    qml/icons/terminal.svg   qml/icons/trash.svg      qml/icons/user.svg
    qml/icons/volume.svg     qml/icons/volume-mute.svg qml/icons/wifi.svg
    qml/icons/wifi-off.svg   qml/icons/wrench.svg
    qml/icons/bluetooth.svg  qml/icons/bluetooth-off.svg qml/icons/plane.svg qml/icons/bell-off.svg
    qml/icons/rotate.svg     qml/icons/leaf.svg          qml/icons/sun.svg
)

qt_add_qml_module(mux
    STATIC
    URI Mux
    VERSION 1.0
    SOURCES
        cpp/Config.h            cpp/Config.cpp
        cpp/SystemStatus.h      cpp/SystemStatus.cpp
        cpp/SystemMonitor.h     cpp/SystemMonitor.cpp
        cpp/QuickSettings.h     cpp/QuickSettings.cpp
        cpp/SystemInfo.h        cpp/SystemInfo.cpp
        cpp/ProcessLauncher.h   cpp/ProcessLauncher.cpp
        cpp/Proc.h              cpp/Proc.cpp
        cpp/XmrId.h             cpp/XmrId.cpp
        cpp/SessionActions.h    cpp/SessionActions.cpp
        cpp/FileOps.h           cpp/FileOps.cpp
        cpp/DesktopEntryModel.h cpp/DesktopEntryModel.cpp
        cpp/LockThemes.h        cpp/LockThemes.cpp
        cpp/LockSession.h       cpp/LockSession.cpp
        cpp/GreetdClient.h      cpp/GreetdClient.cpp
        cpp/IdleMonitor.h       cpp/IdleMonitor.cpp
        cpp/IconProvider.h
        cpp/Runtime.h           cpp/Runtime.cpp
    QML_FILES
        qml/Theme.qml
        qml/HudFrame.qml
        qml/HudIcon.qml
        qml/HudButton.qml
        qml/HudTextField.qml
        qml/HudMenu.qml
        qml/HudMenuItem.qml
        qml/HudSlider.qml
        qml/HudSwitch.qml
        qml/HudComboBox.qml
        qml/HudSeparator.qml
        qml/WifiList.qml
        qml/BtList.qml
        qml/StatusCluster.qml
        qml/ClockPlate.qml
        qml/AvatarFrame.qml
        qml/FilePicker.qml
        qml/HudScrollBar.qml
        qml/MuxLogo.qml
        qml/QuickTile.qml
        qml/ResourceMeter.qml
    RESOURCES
        ${MUX_ICONS}
        qml/images/logo-64.png qml/images/logo-128.png qml/images/logo-256.png
)

target_include_directories(mux PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/cpp ${PAM_INCLUDE_DIR})
target_link_libraries(mux PUBLIC
    Qt6::Core Qt6::Gui Qt6::Qml Qt6::Quick Qt6::QuickControls2 Qt6::Network Qt6::DBus
    ${PAM_LIBRARY})
