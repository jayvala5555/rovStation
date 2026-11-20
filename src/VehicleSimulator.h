#pragma once

#include <array>

namespace rov
{

enum class Mode
{
    Manual = 0,
    DepthHold,
    HeadingHold
};

struct VehicleState
{
    bool armed = false;
    Mode mode = Mode::Manual;

    double roll = 0.0;
    double pitch = 0.0;
    double yaw = 0.0;
    double depth = 0.0;
    double batteryVoltage = 16.8;

    double north = 0.0;
    double east = 0.0;

    // Body-relative surge, sway, heave, and yaw-rate velocities.
    std::array<double, 4> velocity{};
    std::array<double, 4> thrust{};
};

class VehicleSimulator
{
public:
    // setters.
    void setArmed(bool armed);

    void setMode(Mode mode);

    void setTargetDepth(double depth);

    void setTargetHeading(double heading);

    void setManualInput(double forward,
                        double sideways,
                        double vertical,
                        double turning);

    void clearManualInput();

    void update(double deltaSeconds);

    // getters.
    const VehicleState& state() const;

private:
    static double normalizeHeading(double heading);
    static double shortestHeadingError(double target, double current);

    VehicleState m_state;
    std::array<double, 4> m_input{};

    double m_inputAge = 1.0;
    double m_targetDepth = 0.0;
    double m_targetHeading = 0.0;
};

} // namespace rov