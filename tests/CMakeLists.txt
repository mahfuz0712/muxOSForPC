find_package(Qt6 REQUIRED COMPONENTS Test)
enable_testing()

add_executable(test_core test_core.cpp)
target_include_directories(test_core PRIVATE ${CMAKE_SOURCE_DIR}/desktop/lib/cpp)
target_link_libraries(test_core PRIVATE mux muxplugin Qt6::Test Qt6::Quick Qt6::DBus)
add_test(NAME core COMMAND test_core)
set_tests_properties(core PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
