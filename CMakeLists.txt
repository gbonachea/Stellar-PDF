cmake_minimum_required(VERSION 3.16)

project(StellarPDF
    VERSION 1.0.0
    DESCRIPTION "Visor de PDF nativo basado en Qt 6 y Qt PDF"
    LANGUAGES CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_AUTOMOC ON)

find_package(Qt6 6.10 REQUIRED COMPONENTS
    Core
    Gui
    Widgets
    Qml
    Quick
    Pdf
    PrintSupport
    Svg)
find_package(PkgConfig REQUIRED)
pkg_check_modules(POPPLER_QT6 REQUIRED IMPORTED_TARGET poppler-qt6)

qt_standard_project_setup()

set(STELLAR_SOURCES
    src/main.cpp
    src/AnnotationManager.cpp
    src/AnnotationManager.h
    src/PdfController.cpp
    src/PdfController.h
    src/PdfTextUtils.cpp
    src/PdfTextUtils.h
    src/PrintManager.cpp
    src/PrintManager.h
    src/SettingsManager.cpp
    src/SettingsManager.h)

set(STELLAR_QML
    qml/Main.qml
    qml/components/FlatButton.qml
    qml/components/DarkMenuItem.qml
    qml/components/TopBar.qml
    qml/components/Sidebar.qml
    qml/components/Thumbnail.qml
    qml/components/PdfViewer.qml
    qml/components/TwoPageView.qml
    qml/components/SpreadPage.qml
    qml/components/StellarMultiPageView.qml
    qml/components/AnnotationOverlay.qml
    qml/components/DrawingPanel.qml
    qml/components/TextSelectionTools.qml
    qml/components/SearchBar.qml
    qml/components/ZoomControls.qml)

qt_add_resources(STELLAR_RESOURCES resources.qrc)

add_executable(StellarPDF ${STELLAR_SOURCES} ${STELLAR_RESOURCES})

target_include_directories(StellarPDF PRIVATE
    ${CMAKE_CURRENT_SOURCE_DIR}/src)

target_link_libraries(StellarPDF PRIVATE
    Qt6::Core
    Qt6::Gui
    Qt6::Widgets
    Qt6::Qml
    Qt6::Quick
    Qt6::Pdf
    Qt6::PrintSupport
    Qt6::Svg)
target_link_libraries(StellarPDF PRIVATE PkgConfig::POPPLER_QT6)

set_target_properties(StellarPDF PROPERTIES
    WIN32_EXECUTABLE FALSE
    MACOSX_BUNDLE FALSE)

include(CTest)
if(BUILD_TESTING)
    find_package(Qt6 6.10 REQUIRED COMPONENTS Test)
    add_executable(annotation_test
        tests/annotation_test.cpp src/AnnotationManager.cpp src/AnnotationManager.h)
    target_include_directories(annotation_test PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
    target_link_libraries(annotation_test PRIVATE Qt6::Core Qt6::Gui PkgConfig::POPPLER_QT6)
    add_test(NAME annotations COMMAND annotation_test)
    set_tests_properties(annotations PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
    add_executable(text_selection_test tests/text_selection_test.cpp src/PdfTextUtils.cpp)
    target_include_directories(text_selection_test PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
    target_link_libraries(text_selection_test PRIVATE Qt6::Core Qt6::Gui Qt6::Pdf)
    add_test(NAME text_selection COMMAND text_selection_test)
    set_tests_properties(text_selection PROPERTIES ENVIRONMENT "QT_QPA_PLATFORM=offscreen")
    add_executable(selection_ui_test
        tests/selection_ui_test.cpp
        src/PdfController.cpp src/PdfController.h
        src/PdfTextUtils.cpp src/PdfTextUtils.h
        src/AnnotationManager.cpp src/AnnotationManager.h
        src/PrintManager.cpp src/PrintManager.h
        src/SettingsManager.cpp src/SettingsManager.h
        ${STELLAR_RESOURCES})
    target_include_directories(selection_ui_test PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src)
    target_link_libraries(selection_ui_test PRIVATE Qt6::Core Qt6::Gui Qt6::Widgets Qt6::Qml
        Qt6::Quick Qt6::Pdf Qt6::PrintSupport Qt6::Svg Qt6::Test PkgConfig::POPPLER_QT6)
    add_test(NAME selection_ui COMMAND selection_ui_test)
    set_tests_properties(selection_ui PROPERTIES
        ENVIRONMENT "QT_QPA_PLATFORM=offscreen;QT_QUICK_BACKEND=software")
endif()

# ---------------------------------------------------------------------------
# Instalación y paquete .deb
# ---------------------------------------------------------------------------
include(GNUInstallDirs)

install(TARGETS StellarPDF
    RUNTIME DESTINATION ${CMAKE_INSTALL_BINDIR})

install(FILES packaging/stellar-pdf.desktop
    DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/applications)

install(FILES assets/icons/stellarpdf.png
    DESTINATION ${CMAKE_INSTALL_DATAROOTDIR}/pixmaps
    RENAME stellar-pdf.png)

set(CPACK_GENERATOR "DEB")
set(CPACK_PACKAGE_NAME "stellar-pdf")
set(CPACK_PACKAGE_DISPLAY_NAME "Stellar PDF")
set(CPACK_PACKAGE_VERSION "${PROJECT_VERSION}")
set(CPACK_PACKAGE_VENDOR "Stellar PDF")
set(CPACK_PACKAGE_CONTACT "Stellar PDF <stellarpdf@example.com>")
set(CPACK_PACKAGE_DESCRIPTION_SUMMARY "Visor de PDF nativo basado en Qt 6")
set(CPACK_DEBIAN_PACKAGE_SECTION "utils")
set(CPACK_DEBIAN_PACKAGE_PRIORITY "optional")
set(CPACK_DEBIAN_PACKAGE_SHLIBDEPS ON)
find_program(DPKG_EXECUTABLE dpkg)
if(DPKG_EXECUTABLE)
    execute_process(COMMAND ${DPKG_EXECUTABLE} --print-architecture
                    OUTPUT_VARIABLE STELLAR_DEB_ARCH
                    OUTPUT_STRIP_TRAILING_WHITESPACE)
    if(STELLAR_DEB_ARCH)
        set(CPACK_DEBIAN_PACKAGE_ARCHITECTURE "${STELLAR_DEB_ARCH}")
    endif()
endif()
set(CPACK_DEBIAN_PACKAGE_DEPENDS
    "libc6 (>= 2.34), libstdc++6 (>= 12), libqt6core6 (>= 6.6), libqt6gui6 (>= 6.6), libqt6widgets6 (>= 6.6), libqt6qml6 (>= 6.6), libqt6quick6 (>= 6.6), libqt6pdf6 (>= 6.6), libqt6printsupport6 (>= 6.6), libpoppler-qt6-3, qml6-module-qtquick, qml6-module-qtquick-controls, qml6-module-qtquick-layouts, qml6-module-qtquick-templates, qml6-module-qtquick-window, qml6-module-qtquick-shapes, qml6-module-qtqml-workerscript, qml6-module-qtquick-pdf, qt6-svg-plugins")
include(CPack)
