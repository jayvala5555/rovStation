#include <algorithm>
#include <cmath>

#include <VehicleSimulator.h>

namespace rov
{


namespace
{

constexpr double Pi = 3.14159265358979323846;
constexpr double InputTimeout = 1.0;
constexpr double ThrusterTimeConstant = 0.15;

double clampCommand(double value)
{
    return std::clamp(value, -1.0, 1.0);
}

} // namespace


void VehicleSimulator::setArmed(bool armed)
{
    m_state.armed = armed;
    clearManualInput();

    // Disarm bypasses the thruster lag: actual thrust becomes zero now.
    if (!armed)
        m_state.thrust.fill(0.0);
}

void VehicleSimulator::setMode(Mode mode)
{
    if (m_state.mode == mode)
        return;
    
    clearManualInput();
    // A previous mode must not leave residual actuator output behind.
    m_state.thrust.fill(0.0);

    m_state.mode = mode;

    // Enter a hold mode without commanding a jump to an old target. Keep current values as target until apply targets is triggered.    
    if (mode == Mode::DepthHold)
        m_targetDepth = m_state.depth;

    if (mode == Mode::HeadingHold)
        m_targetHeading = m_state.yaw;
}

void VehicleSimulator::setTargetDepth(double depth)
{
    m_targetDepth = std::clamp(depth, 0.0, 100.0);
}

void VehicleSimulator::setTargetHeading(double heading)
{
    m_targetHeading = normalizeHeading(heading);
}

void VehicleSimulator::setManualInput(double forward,
                                     double sideways,
                                     double vertical,
                                     double turning)
{
    m_input = {
        clampCommand(forward),
        clampCommand(sideways),
        clampCommand(vertical),
        clampCommand(turning)
    };

    m_inputAge = 0.0;
}

void VehicleSimulator::clearManualInput()
{
    m_input.fill(0.0);
    m_inputAge = InputTimeout;

    // Clear immediately on key release or input-panel focus loss.
    m_state.thrust.fill(0.0);
}

const VehicleState& VehicleSimulator::state() const
{
    return m_state;
}

double VehicleSimulator::normalizeHeading(double heading)
{
    heading = std::fmod(heading, 360.0);
    return heading < 0.0 ? heading + 360.0 : heading;
}

double VehicleSimulator::shortestHeadingError(double target, double current)
{
    return std::remainder(target - current, 360.0);
}

void VehicleSimulator::update(double dt)
{
    if (dt <= 0.0)
        return;

    m_inputAge += dt;

    const bool inputExpired = m_inputAge >= InputTimeout;

    std::array<double, 4> desired{};

    if (m_state.armed)
    {
        if (!inputExpired)
            desired = m_input;

        if (m_state.mode == Mode::DepthHold)
        {
            const double error = m_targetDepth - m_state.depth;

            desired[2] = clampCommand(
                0.8 * error - 0.9 * m_state.velocity[2]
            );
        }

        if (m_state.mode == Mode::HeadingHold)
        {
            const double error =
                shortestHeadingError(m_targetHeading, m_state.yaw);

            desired[3] = clampCommand(
                0.025 * error - 0.035 * m_state.velocity[3]
            );
        }
    }

    const double response =
        1.0 - std::exp(-dt / ThrusterTimeConstant);

    for (int axis = 0; axis < 4; ++axis)
    {
        const bool automaticAxis =
            (m_state.mode == Mode::DepthHold && axis == 2) ||
            (m_state.mode == Mode::HeadingHold && axis == 3);

        const bool forceZero = !m_state.armed || (inputExpired && !automaticAxis);

        if (forceZero)
        {
            // A timeout must zero actual output, not merely its target.
            m_state.thrust[axis] = 0.0;
        }
        else
        {
            m_state.thrust[axis] +=
                response * (desired[axis] - m_state.thrust[axis]);
        }
    }

    const std::array<double, 4> acceleration = {
        1.6, 1.2, 1.0, 55.0
    };

    const std::array<double, 4> drag = {
        1.1, 1.2, 1.4, 1.8
    };

    for (int axis = 0; axis < 4; ++axis)
    {
        const double rate =
            acceleration[axis] * m_state.thrust[axis] -
            drag[axis] * m_state.velocity[axis];

        m_state.velocity[axis] += rate * dt;
    }

    m_state.yaw = normalizeHeading(
        m_state.yaw + m_state.velocity[3] * dt
    );

    const double headingRadians = m_state.yaw * Pi / 180.0;

    const double northVelocity =
        m_state.velocity[0] * std::cos(headingRadians) -
        m_state.velocity[1] * std::sin(headingRadians);

    const double eastVelocity =
        m_state.velocity[0] * std::sin(headingRadians) +
        m_state.velocity[1] * std::cos(headingRadians);

    m_state.north += northVelocity * dt;
    m_state.east += eastVelocity * dt;
    m_state.depth += m_state.velocity[2] * dt;

    if (m_state.depth < 0.0)
    {
        m_state.depth = 0.0;
        m_state.velocity[2] = std::max(0.0, m_state.velocity[2]);
    }

    // Illustrative attitude response, not a six-DOF physics model.
    const double attitudeResponse = 1.0 - std::exp(-3.0 * dt);

    m_state.roll += attitudeResponse *
        (8.0 * m_state.thrust[1] - m_state.roll);

    m_state.pitch += attitudeResponse *
        (-8.0 * m_state.thrust[0] - m_state.pitch);

    double load = 0.0;

    for (double thrust : m_state.thrust)
        load += std::abs(thrust);

    m_state.batteryVoltage = std::max(
        12.0,
        m_state.batteryVoltage - (0.0002 + 0.0008 * load) * dt
    );
}

} // namespace rov
