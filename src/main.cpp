#include "StationController.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

int main(int argc, char* argv[])
{
    // Prevent older bundled GTK3 libraries from crashing on GNOME Wayland (fix for error, when running from VS code terminal)
    // qputenv("GDK_BACKEND", "x11");

    /*
        For a Qt application, the explicit Qt display-backend setting is:
            $ QT_QPA_PLATFORM=xcb ./build/RovStation
        Qt documents xcb as its X11 platform plugin and QT_QPA_PLATFORM as the environment variable for choosing the platform plugin.
    */

    QGuiApplication application(argc, argv);

    QCoreApplication::setApplicationName("RovStation");
    QCoreApplication::setOrganizationName("RovStation");

    QQuickStyle::setStyle("Basic");

    StationController station;

    QObject::connect(
        &application,
        &QGuiApplication::applicationStateChanged,
        &station,
        [&station](Qt::ApplicationState state) {
            if (state != Qt::ApplicationActive)
                station.clearManualInput();
        }
    );

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("station", &station);

    engine.load(QUrl(QStringLiteral("qrc:/qml/main.qml")));

    if (engine.rootObjects().isEmpty())
        return -1;

    return application.exec();
}