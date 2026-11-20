#pragma once

#include "VehicleSimulator.h"

#include <QElapsedTimer>
#include <QObject>
#include <QTimer>
#include <QVariantMap>

class StationController final : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QVariantMap telemetry
               READ telemetry
               NOTIFY telemetryChanged)

public:
    // constructor.
    explicit StationController(QObject* parent = nullptr);

    // setters.
    Q_INVOKABLE void setArmed(bool armed);

    Q_INVOKABLE void setMode(int mode);

    Q_INVOKABLE void setTargets(double depth, double heading);

    Q_INVOKABLE void setManualInput(double forward,
                                    double sideways,
                                    double vertical,
                                    double turning);

    Q_INVOKABLE void clearManualInput();

    // getters.
    QVariantMap telemetry() const;

signals:
    void telemetryChanged();

private:
    void update();

    rov::VehicleSimulator m_vehicle;
    QTimer m_timer;
    QElapsedTimer m_clock;
};