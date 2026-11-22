# setting minimum required CMake version
cmake_minimum_required(VERSION 3.21)

# setup project name and version 
project(rovStation VERSION 0.1.0 LANGUAGES CXX)

# setting minimum required Cpp version
set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)

# setting minimum required Qt version and related packages
find_package(Qt6 6.5 REQUIRED COMPONENTS
    Quick
    QuickControls2
    Location
    Positioning
)

# setup for Qt project
qt_standard_project_setup()

# adding executable files in Qt project
qt_add_executable(rovStation
    src/main.cpp
    src/VehicleSimulator.h
    src/VehicleSimulator.cpp
    src/StationController.h
    src/StationController.cpp
)

# adding QML file
qt_add_resources(rovStation "application_resources"
    PREFIX "/"
    FILES
        qml/main.qml
)

# directory where files are located related to project
target_include_directories(rovStation PRIVATE src)

# linking libraries or packages with project
target_link_libraries(rovStation PRIVATE
    Qt6::Quick
    Qt6::QuickControls2
    Qt6::Location
    Qt6::Positioning
)

# setting properties for project on diffrent operating systems
set_target_properties(rovStation PROPERTIES
    WIN32_EXECUTABLE TRUE
    MACOSX_BUNDLE TRUE
)

# install setup for project
install(TARGETS rovStation
    BUNDLE DESTINATION .
    RUNTIME DESTINATION bin
)