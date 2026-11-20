#include "StationController.h"

#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickStyle>

int main(int argc, char* argv[])
{
    QGuiApplication application(argc, argv);

    QCoreApplication::setApplicationName("RovStation");
    QCoreApplication::setOrganizationName("RovStation");

    QQuickStyle::setStyle("Basic");

    StationController station;

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("station", &station);

    engine.load(QUrl(QStringLiteral("qrc:/qml/main.qml")));

    if (engine.rootObjects().isEmpty())
        return -1;

    return application.exec();
}