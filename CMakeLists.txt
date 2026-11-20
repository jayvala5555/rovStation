cmake_minimum_required(VERSION 3.21)

project(rovStation VERSION 0.1.0 LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

find_package(Qt6 6.5 REQUIRED COMPONENTS
    Quick
    QuickControls2
    Location
    Positioning
)

qt_standard_project_setup()

qt_add_executable(rovStation
    src/main.cpp
    src/VehicleSimulator.h
    src/VehicleSimulator.cpp
    src/StationController.h
    src/StationController.cpp
)

qt_add_resources(rovStation "application_resources"
    PREFIX "/"
    FILES
        qml/main.qml
)

target_include_directories(rovStation PRIVATE src)

target_link_libraries(rovStation PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Location
    Qt6::Positioning
)

set_target_properties(rovStation PROPERTIES
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE TRUE
)

install(TARGETS rovStation
    BUNDLE DESTINATION .
    RUNTIME DESTINATION bin
)