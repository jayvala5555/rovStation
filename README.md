# ROV Telemetry Ground Station

<!-- 
    |====== Conventions ======|
    Depth +ve downward (meters)
    Heading normalized to [0, 360] (degrees) [0->north, 90->east]
    Forward and sideways commands are body-relative
    +ve Sideways input -> move right
    +ve Vertical input -> increase depth
    +ve Turning input -> increase heading
    Command and Thruster Output normalized to [-1, 1]
    hold controller -> PD controller
 -->

A native C++ / Qt Quick desktop application for monitoring and controlling a simulated underwater Remotely Operated Vehicle (ROV).

<!-- Built as a focused implementation of the ROV Telemetry Ground Station technical assessment. -->

## Project status

Initial prototype.

The project implements a local vehicle simulator and operator dashboard in a single desktop executable. Build verification and manual acceptance testing should be completed on the target machine.

This is a simulation project, not a production vehicle-control system.

## Features

- Forward/backward, sideways, vertical, and turning movement.
- Velocity-dependent drag.
- First-order thruster response lag.
- Arm and Disarm controls.
- Manual, Depth Hold, and Heading Hold modes.
- Keyboard movement controls.
- Target depth and heading inputs.
- Live armed state, mode, roll, pitch, heading, depth, and battery voltage.
- Live depth-versus-time plot.
- Embedded OpenStreetMap view.
- Simulated geographic position derived from local displacement.
- Immediate zero thrust when disarmed.
- One-second manual-input expiry.
- Input clearing on keyboard-panel focus loss and application deactivation.

## Technology

- C++17
- Qt 6.5 or newer, with the required modules installed
- Qt Quick / QML
- Qt Quick Controls
- Qt Location
- Qt Positioning
- CMake 3.21 or newer

The application does not use a browser, web application framework, physical hardware, ROS, MAVLink, or SITL.

## Architecture

```text
QML Dashboard
      |
      v
StationController
      |
      v
VehicleSimulator
```

### VehicleSimulator

Owns:

- Vehicle state.
- Normalized operator commands.
- Thruster response.
- Motion integration.
- Drag.
- Depth and heading controllers.
- Disarm and command-expiry enforcement.

It has no dependency on QML.

### StationController

Owns:

- Qt-facing telemetry.
- Operator-action entry points.
- Simulation scheduling.
- Input validation.
- Bounded simulation catch-up.

### QML Dashboard

Owns:

- Dashboard layout.
- Keyboard input capture.
- Control widgets.
- Depth history rendering.
- Map presentation.
- Vehicle illustration.

Physics and hold-control calculations are not implemented in QML.

## Directory structure

```text
RovStation/
├── CMakeLists.txt
├── README.md
├── .gitignore
├── src/
│   ├── main.cpp
│   ├── VehicleSimulator.h
│   ├── VehicleSimulator.cpp
│   ├── StationController.h
│   └── StationController.cpp
└── qml/
    └── Main.qml
```

## Prerequisites

Install a Qt desktop development kit containing:

- Qt Quick.
- Qt Quick Controls.
- Qt Location.
- Qt Positioning.
- A compatible C++ compiler.
- CMake.

Online map tiles require network access.

## Build and run

### Qt Creator

1. Open `CMakeLists.txt`.
2. Select an installed Qt 6 desktop kit.
3. Configure the project.
4. Build.
5. Run `RovStation`.

### Command line

From a Qt-configured terminal (run commands in this folder):

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug
cmake --build build --parallel
```

If Qt is not discovered automatically:

```bash
cmake -S . -B build \
  -DCMAKE_PREFIX_PATH="<your-Qt-desktop-kit-directory>"
```

The executable output directory depends on the platform and generator. Now run application where executable is located:

```bash
./rovStation
```

## Controls

Click the vehicle/keyboard panel before using movement keys.

| Key | Action |
|---|---|
| W | Forward |
| S | Backward |
| A | Move left |
| D | Move right |
| R | Move up / decrease depth |
| F | Move down / increase depth |
| Q | Turn left / decrease heading |
| E | Turn right / increase heading |
| Escape | Disarm while the keyboard panel has focus |

Clicking another control removes movement focus and clears manual commands.

The Disarm button remains available independently of keyboard-panel focus.

## Operating modes

### Manual

All four commanded axes are operator-controlled.

Commands are normalized to the range `[-1, 1]`.

While a movement key is held and the keyboard panel has focus, the interface refreshes the command every 50 ms.

### Depth Hold

A proportional-derivative controller owns vertical thrust and attempts to maintain the selected depth.

Forward, sideways, and turning axes remain operator-controlled.

### Heading Hold

A proportional-derivative controller owns turning thrust and attempts to maintain the selected heading.

The controller uses the shortest signed angular error across the 0°/360° boundary.

Forward, sideways, and vertical axes remain operator-controlled.

### Target inputs

Set the desired depth and heading, then click `Apply targets`.

Targets are not automatically captured when entering a hold mode.

## Units and conventions

| Quantity | Convention |
|---|---|
| Depth | Metres, positive downward |
| Heading | Degrees in `[0, 360)` |
| Heading 0° | North |
| Heading 90° | East |
| Forward / sideways | Body-relative |
| Positive sideways | Right |
| Positive vertical command | Down |
| Positive turning command | Increasing heading |
| Battery | Volts |
| Thrust | Normalized actuator output |

## Simulation Model

The application contains a small mathematical vehicle model. It is intended
to demonstrate operator controls, telemetry, hold modes, and safety behavior.

It is not a high-fidelity underwater physics simulator.

<details>

<summary>More details about the model</summary>

### 1. Four controlled motion axes

The simulator accepts four normalized commands:

| Axis | Meaning | Positive command |
|---|---|---|
| Surge | Forward/backward motion | Forward |
| Sway | Sideways motion | Right |
| Heave | Vertical motion | Down |
| Yaw | Turning | Increasing heading |

Each command is between -1 and +1.

For example:

- Forward command +1 means maximum requested forward effort.
- Forward command 0 means no requested forward effort.
- Forward command -1 means maximum requested backward effort.

These are normalized control values, not thrust measurements in newtons.

### 2. Requested thrust and actual thrust are different

A command does not immediately produce its full requested output.

Instead, actual thruster output approaches the requested output gradually.
This represents a simplified thruster-response lag.

The update is:

    response = 1 - exp(-dt / timeConstant)

    actualThrust += response * (requestedThrust - actualThrust)

Here:

- dt is the simulated time step in seconds.
- timeConstant is 0.15 seconds.
- requestedThrust is the desired normalized output.
- actualThrust is the current normalized actuator output.

After one time constant, a step response reaches approximately 63% of its
final value, assuming the requested output stays constant.

This is a smooth lag, not a fixed delay during which nothing happens.

Safety-related zeroing bypasses this lag.

### 3. Thrust changes velocity

Each axis stores its own velocity.

At each simulation step:

    acceleration = accelerationGain * actualThrust - dragGain * velocity

    velocity += acceleration * dt

The first term accelerates the vehicle.

The second term opposes existing motion and represents simple linear drag.

As speed increases, drag increases. With a constant command, the model
eventually approaches a speed where propulsion and drag balance.

The gains are chosen for a controllable demonstration, not calibrated
against a real vehicle.

### 4. Velocity changes position

For vertical motion:

    depth += verticalVelocity * dt

Depth is measured in metres and increases downward.

For heading:

    heading += yawRate * dt

Heading is then normalized into the range [0, 360) degrees.

Horizontal velocities are body-relative. They are rotated into the
north/east reference frame using the current heading before updating
horizontal position.

At heading 0 degrees:

- Forward motion increases north position.
- Rightward motion increases east position.

At heading 90 degrees:

- Forward motion increases east position.
- Rightward motion decreases north position.

### 5. Surface boundary

Depth cannot become negative.

When the simulated vehicle reaches the surface while moving upward:

- Depth is set to zero.
- Upward vertical velocity is removed.

There is no seabed or underwater collision model.

### 6. Depth Hold

Depth Hold calculates a vertical command using:

    depthError = targetDepth - currentDepth

    verticalCommand =
        0.8 * depthError - 0.9 * verticalVelocity

The command is clamped to [-1, +1].

The error term pushes the vehicle toward the target depth.

The velocity term reduces the command when the vehicle is already moving
toward the target. This helps reduce overshoot.

Entering Depth Hold captures the current depth.

Editing the depth input does not issue a command. Press Apply targets to
command the entered depth while Depth Hold is selected.

### 7. Heading Hold

Heading Hold calculates a turning command using:

    headingError = shortestSignedAngle(targetHeading - currentHeading)

    turningCommand =
        0.025 * headingError - 0.035 * yawRate

The command is clamped to [-1, +1].

The heading error uses the shortest path around the circle.

For example, from 350 degrees to 10 degrees, the error is +20 degrees,
not -340 degrees.

Entering Heading Hold captures the current heading.

Press Apply targets to command the entered heading while Heading Hold
is selected.

### 8. Roll and pitch

Roll and pitch are illustrative telemetry values:

- Sideways thrust produces a small roll response.
- Forward thrust produces a small pitch response.
- Both gradually return toward zero when the corresponding output is zero.

They are not calculated from vehicle mass, inertia, buoyancy, or torque.

The vehicle graphic primarily indicates heading; it is not a full 3D
attitude visualization.

### 9. Battery voltage

Battery voltage starts at 16.8 V.

It decreases using a small baseline drain plus a drain proportional to
the sum of absolute normalized thruster outputs.

The model has a lower display limit of 12.0 V.

This is not a battery chemistry model and must not be interpreted as an
accurate state-of-charge estimate.

### 10. Timing

A Qt timer requests simulation updates approximately every 20 ms.

Actual elapsed time is measured rather than assuming every timer event
arrives exactly on schedule.

Long updates are divided into steps no larger than 20 ms.

Catch-up work is capped at 0.25 seconds per update to keep the interface
responsive. After a long stall, some elapsed wall-clock time is therefore
not simulated.

A stall of one second or more also clears previous manual input.

### 11. Safety and motion are separate

Disarming immediately sets actual thruster output to zero.

Manual commands also expire after one second without fresh input.

Zero thrust does not instantly mean zero velocity. Existing motion decays
through drag.

The model assumes neutral buoyancy: there is no constant sinking or rising
force at zero thrust.

### 12. Limits of this model

The simulation does not model:

- Individual physical thruster placement or mixing.
- Mass and inertia tensors.
- Detailed fluid dynamics.
- Added mass.
- Realistic buoyancy and ballast.
- Water current.
- Tether forces.
- Sensor noise.
- Collisions.
- Real battery chemistry.

Its purpose is a small, understandable, working assessment prototype.

</details>

## Safety behavior

### Disarmed state

Disarming immediately clears operator input and sets actual thruster outputs to zero.

The thruster response lag is bypassed for disarm.

Existing velocity may decay through drag; disarming does not teleport the vehicle to rest.

### Manual-command expiry

Manual commands expire after one second without a fresh operator command.

Expired manual axes have their actual output forced to zero.

In Manual mode, this applies to all four axes.

In hold modes, the autonomous hold axis remains active while armed; operator-controlled axes still expire.

### Focus loss

Losing keyboard-panel focus or application activation clears manual input.

### Mode changes

Changing modes clears operator input and previous actuator output.

### Limitations

The watchdog runs within the application event loop. It is not an independent hardware safety mechanism.

The current implementation must not be used to control physical thrusters.

## Depth plot

The dashboard samples simulated depth approximately every 100 ms.

It retains a rolling 30-second history.

Depth increases downward on the plot.

## Map

The application embeds Qt Location's OpenStreetMap plugin.

The displayed position is calculated from local simulated north/east displacement around a fixed reference coordinate.

It is not a physical GPS measurement.

Map tile availability depends on network access and provider availability. A map failure does not stop the local simulation.

Map attribution remains visible.

## Manual acceptance checklist

- [X] Application builds and opens.
- [X] Startup is disarmed.
- [X] All required telemetry values are visible.
- [X] Arm and Disarm work.
- [X] Disarmed thrust remains zero.
- [X] Forward and sideways movement work.
- [X] Vertical movement works.
- [X] Turning and heading wrapping work.
- [X] Key release clears thrust.
- [X] Focus loss clears manual input.
- [X] One-second command expiry is independently verified.
- [X] Clicking outside the keyboard panel removes keyboard control.
- [X] Switching applications clears manual input and keyboard focus.
- [X] Returning to the application requires clicking the panel again.
- [X] Depth Hold approaches the requested target.
- [X] Heading Hold approaches the requested target.
- [X] Heading Hold uses the short path across north.
- [X] Entering Depth Hold captures current depth.
- [X] Entering Heading Hold captures current heading.
- [X] Editing target inputs alone does not command movement.
- [X] Apply targets commands the active hold-mode target.
- [X] Depth history updates.
- [ ] OpenStreetMap renders when network access is available.
- [ ] Map failure is handled without stopping the simulator.
- [X] Interface remains responsive during operation.

## Video walkthrough

Suggested sequence:

1. Show the main dashboard.
2. Point out armed state and operating mode.
3. Show roll, pitch, heading, depth, and battery voltage.
4. Show Arm and Disarm controls.
5. Show the three mode choices.
6. Show target depth and heading inputs.
7. Show depth history with simulated data.
8. Show the embedded map.

The assessment requests an interface walkthrough.

## Design tradeoffs

### Single executable first

The operator interface and vehicle simulator are separate classes in one application.

This avoids introducing transport complexity before the required behaviors are complete.

### No external vehicle framework

The assessment does not require MAVLink, ROS, SITL, or physical hardware.

A small local simulator keeps the code easier to understand and modify.

### No external vehicle graphics

The vehicle indicator is drawn using QML primitives.

### Compact initial UI

The dashboard initially lives in one QML file.

It can be split into reusable components after the baseline is verified.

## Known limitations

- Simplified vehicle dynamics.
- No collision model or seabed.
- No simulated water current.
- Illustrative roll and pitch.
- Simplified battery model.
- No joystick integration.
- No CSV logging.
- No network transport.
- No authentication or encryption.
- No physical actuator adapter.
- No automated test suite in the initial baseline.
- No claim of production readiness.

## Future work

<!-- Only after the baseline passes its acceptance checks: -->

1. Add simulator unit tests.
2. Split dashboard sections into reusable QML components.
3. Add CSV telemetry logging.
4. Add optional joystick support.
5. Define a versioned command/telemetry protocol.
6. Add a separate simulator process and TCP transport.
7. Add connection-loss handling and protocol validation.
8. Explore a hardware adapter with independent vehicle-side safety.

## AI assistance disclosure

Perplexity was used to assist with:

- Requirement breakdown.
- Initial architecture proposals.
- Draft C++, QML, and CMake code.
- Suggested manual acceptance checks.

AI-generated material requires developer review and local verification.

<!-- Before submission, update this section to describe the tools actually used and the changes, tests, and review actually performed.

The developer remains responsible for understanding, explaining, and modifying the implementation. -->

## Attribution

Map data: © OpenStreetMap contributors.

Qt and related names are trademarks of their respective owners.