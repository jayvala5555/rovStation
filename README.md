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

From a Qt-configured terminal:

```bash
cmake -S . -B build -DCMAKE_BUILD_TYPE=Debug
cmake --build build --parallel
```

If Qt is not discovered automatically:

```bash
cmake -S . -B build \
  -DCMAKE_PREFIX_PATH="<your-Qt-desktop-kit-directory>"
```

The executable output directory depends on the platform and generator.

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

## Simulation model

The simulator models four commanded axes:

- Surge (Forward and backward linear movement)
- Sway (Side-to-side linear movement (left-to-right))
- Heave (Up and down linear movement)
- Yaw (Left and right rotational swing around the vertical axis)

Each axis uses:

```text
desired thrust
    -> first-order actuator lag
    -> acceleration minus velocity-dependent drag
    -> velocity
    -> integrated position or heading
```

The thruster time constant is 0.15 seconds.

A nominal 20 ms timer schedules updates. Elapsed time is measured, and delayed updates are integrated using bounded substeps.

Roll and pitch are illustrative responses to horizontal thrust. They are not outputs of a full six-degree-of-freedom rigid-body model.

Battery voltage uses a simple load-dependent discharge approximation.

The vehicle is modeled as neutrally buoyant at zero thrust.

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
- [X] Depth Hold approaches the requested target.
- [X] Heading Hold approaches the requested target.
- [X] Heading Hold uses the short path across north.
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

The assessment requests an interface walkthrough. Be prepared to explain the implementation and safety behavior separately during the interview.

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