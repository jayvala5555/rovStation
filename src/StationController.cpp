#include <algorithm>
#include <cmath>

#include "StationController.h"

StationController::StationController(QObject* parent)
    : QObject(parent)
{
    m_timer.setInterval(20);
    m_timer.setTimerType(Qt::PreciseTimer);

    connect(&m_timer,
            &QTimer::timeout,
            this,
            &StationController::update);

    m_clock.start();
    m_timer.start();
}

QVariantMap StationController::telemetry() const
{
    const auto& state = m_vehicle.state();

    const double thrustLoad =
        std::abs(state.thrust[0]) +
        std::abs(state.thrust[1]) +
        std::abs(state.thrust[2]) +
        std::abs(state.thrust[3]);

    return {
        {"armed", state.armed},
        {"mode", static_cast<int>(state.mode)},
        {"roll", state.roll},
        {"pitch", state.pitch},
        {"yaw", state.yaw},
        {"depth", state.depth},
        {"battery", state.batteryVoltage},
        {"north", state.north},
        {"east", state.east},
        {"thrustLoad", thrustLoad}
    };
}

void StationController::setArmed(bool armed)
{
    m_vehicle.setArmed(armed);
    emit telemetryChanged();
}

void StationController::setMode(int mode)
{
    if (mode < 0 || mode > 2)
        return;

    m_vehicle.setMode(static_cast<rov::Mode>(mode));
    emit telemetryChanged();
}

void StationController::setTargets(double depth, double heading)
{
    if (!std::isfinite(depth) || !std::isfinite(heading))
        return;

    const auto currMode = m_vehicle.state().mode;

    if (currMode == rov::Mode::DepthHold)
        m_vehicle.setTargetDepth(depth);

    if (currMode == rov::Mode::HeadingHold)
        m_vehicle.setTargetHeading(heading);
}

void StationController::setManualInput(double forward,
                                       double sideways,
                                       double vertical,
                                       double turning)
{
    if (!std::isfinite(forward) ||
        !std::isfinite(sideways) ||
        !std::isfinite(vertical) ||
        !std::isfinite(turning))
    {
        return;
    }

    m_vehicle.setManualInput(forward, sideways, vertical, turning);
}

void StationController::clearManualInput()
{
    m_vehicle.clearManualInput();
    emit telemetryChanged();
}

void StationController::update()
{
    const double elapsed =
        static_cast<double>(m_clock.nsecsElapsed()) / 1.0e9;

    m_clock.restart();

    // A long event-loop stall invalidates old operator commands.
    if (elapsed >= 1.0)
        m_vehicle.clearManualInput();

    // Bound catch-up work so a delayed frame cannot freeze the interface.
    double remaining = std::clamp(elapsed, 0.0, 0.25);

    while (remaining > 0.0)
    {
        const double step = std::min(remaining, 0.02);
        m_vehicle.update(step);
        remaining -= step;
    }

    emit telemetryChanged();
}