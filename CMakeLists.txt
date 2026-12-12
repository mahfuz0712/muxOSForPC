cmake_minimum_required(VERSION 3.21)
project(muxos VERSION 0.1.0 LANGUAGES CXX
    DESCRIPTION "muxOS desktop environment, applications and installer")

set(CMAKE_CXX_STANDARD 20)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_EXPORT_COMPILE_COMMANDS ON)

include(GNUInstallDirs)
set(CMAKE_INSTALL_DOCDIR "${CMAKE_INSTALL_DATADIR}/doc/mux-desktop")

find_package(Qt6 6.5 REQUIRED COMPONENTS Core Gui Qml Quick QuickControls2 DBus Network)
qt_standard_project_setup(REQUIRES 6.5)

option(MUX_BUILD_DESKTOP   "Build compositor, greeter, session files" ON)
option(MUX_BUILD_APPS      "Build core applications"                  ON)
option(MUX_BUILD_INSTALLER "Build the installer UI and helper"        ON)
option(MUX_BUILD_TESTS     "Build unit tests"                         ON)

set(MUX_DATA_DIR "${CMAKE_INSTALL_DATADIR}/mux")
set(MUX_LIB_DIR  "lib/mux")
add_compile_definitions(MUX_VERSION="${PROJECT_VERSION}")

include(cmake/MuxApp.cmake)

add_subdirectory(desktop/lib)
if(MUX_BUILD_DESKTOP)
    add_subdirectory(desktop)
endif()
if(MUX_BUILD_APPS)
    add_subdirectory(apps)
endif()
if(MUX_BUILD_INSTALLER)
    add_subdirectory(installer)
endif()
add_subdirectory(assets)
add_subdirectory(distro/branding)
if(MUX_BUILD_TESTS)
    enable_testing()
    add_subdirectory(tests)
endif()
