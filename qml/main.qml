import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtLocation
import QtPositioning

ApplicationWindow {
    id: root

    width: 1280
    height: 820
    minimumWidth: 1000
    minimumHeight: 720

    visible: true
    title: "RovStation | Telemetry Ground Station"
    color: "#0b1220"

    property var data: station.telemetry
    property var modeNames: ["Manual", "Depth Hold", "Heading Hold"]

    // Fixed reference position; no physical GPS receiver is used.
    readonly property real referenceLatitude: 19.80
    readonly property real referenceLongitude: 85.82

    readonly property real vehicleLatitude:
        referenceLatitude + Number(data.north) / 111320.0

    readonly property real vehicleLongitude:
        referenceLongitude +
        Number(data.east) /
        (111320.0 * Math.cos(referenceLatitude * Math.PI / 180.0))

    Item {
        id: neutralFocus
        visible: true
        width: 0
        height: 0
    }
    
    function disableKeyboardControl() {
        pilot.resetInput()
        neutralFocus.forceActiveFocus(Qt.OtherFocusReason)
    }

    onActiveChanged: {
        if (!active)
            disableKeyboardControl()
            // pilot.resetInput()
    }

    component MetricCard: Rectangle {
        property string caption
        property string reading

        Layout.fillWidth: true
        Layout.preferredHeight: 78

        radius: 10
        color: "#172338"
        border.color: "#293b55"

        Column {
            anchors.centerIn: parent
            spacing: 6

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: caption
                color: "#99acc7"
                font.pixelSize: 12
            }

            Label {
                anchors.horizontalCenter: parent.horizontalCenter
                text: reading
                color: "#e7f0ff"
                font.pixelSize: 21
                font.bold: true
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 18
        spacing: 14

        RowLayout {
            Layout.fillWidth: true

            ColumnLayout {
                Label {
                    text: "ROVSTATION"
                    color: "#eef5ff"
                    font.pixelSize: 25
                    font.bold: true
                }

                Label {
                    text: "Native desktop simulator • local vehicle"
                    color: "#8ca4c4"
                }
            }

            Item {
                Layout.fillWidth: true
            }

            Label {
                text: root.data.armed ? "ARMED" : "DISARMED"
                color: root.data.armed ? "#ffb454" : "#71e0b0"
                font.bold: true
                font.pixelSize: 18
            }

            Label {
                text: " | " + root.modeNames[Number(root.data.mode)]
                color: "#cbd9ed"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            MetricCard {
                caption: "ROLL"
                reading: Number(root.data.roll).toFixed(1) + "°"
            }

            MetricCard {
                caption: "PITCH"
                reading: Number(root.data.pitch).toFixed(1) + "°"
            }

            MetricCard {
                caption: "HEADING"
                reading: Number(root.data.yaw).toFixed(1) + "°"
            }

            MetricCard {
                caption: "DEPTH"
                reading: Number(root.data.depth).toFixed(2) + " m"
            }

            MetricCard {
                caption: "BATTERY"
                reading: Number(root.data.battery).toFixed(2) + " V"
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: 10

            Button {
                text: "Arm"
                enabled: !root.data.armed
                onClicked: {
                    pilot.resetInput()
                    station.setArmed(true)
                }
            }

            Button {
                text: "Disarm"
                enabled: root.data.armed
                onClicked: {
                    pilot.resetInput()
                    station.setArmed(false)
                }
            }

            ComboBox {
                id: modeBox

                Layout.preferredWidth: 170
                model: root.modeNames

                onActivated: {
                    pilot.resetInput()
                    station.setMode(currentIndex)
                }
            }

            Label {
                text: "Depth (m)"
                color: "#cbd9ed"
            }

            SpinBox {
                id: depthTarget

                from: 0
                to: 100
                value: 3
                editable: true

                enabled: Number(root.data.mode) === 1
            }

            Label {
                text: "Heading (°)"
                color: "#cbd9ed"
            }

            SpinBox {
                id: headingTarget

                from: 0
                to: 359
                value: 90
                editable: true

                enabled: Number(root.data.mode) === 2
            }

            Button {
                text: "Apply targets"
                enabled: Number(root.data.mode) !== 0

                onClicked: station.setTargets(
                    depthTarget.value,
                    headingTarget.value
                )
            }

            Item {
                Layout.fillWidth: true
            }
        }

        RowLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            spacing: 14

            Rectangle {
                id: pilot

                Layout.preferredWidth: 330
                Layout.fillHeight: true

                color: "#121e30"
                radius: 12
                border.width: 2
                border.color: activeFocus && root.active ? "#53cbe8" : "#293b55"

                property var held: ({})

                function resetInput() {
                    held = ({})
                    station.clearManualInput()
                }

                function axis(positive, negative) {
                    return (held[positive] ? 1 : 0) -
                           (held[negative] ? 1 : 0)
                }

                function sendInput() {
                    const forward = axis(Qt.Key_W, Qt.Key_S)
                    const sideways = axis(Qt.Key_D, Qt.Key_A)
                    const vertical = axis(Qt.Key_F, Qt.Key_R)
                    const turning = axis(Qt.Key_E, Qt.Key_Q)

                    if (forward || sideways || vertical || turning) {
                        station.setManualInput(
                            forward, sideways, vertical, turning
                        )
                    } else {
                        station.clearManualInput()
                    }
                }

                function isMovementKey(key) {
                    return key === Qt.Key_W || key === Qt.Key_S ||
                           key === Qt.Key_A || key === Qt.Key_D ||
                           key === Qt.Key_R || key === Qt.Key_F ||
                           key === Qt.Key_Q || key === Qt.Key_E
                }

                onActiveFocusChanged: {
                    if (!activeFocus)
                        resetInput()
                }

                Keys.onPressed: function(event) {
                    if (!root.active || !pilot.activeFocus) {
                        event.accepted = false
                        return
                    }

                    if (event.key === Qt.Key_Escape) {
                        resetInput()
                        station.setArmed(false)
                        event.accepted = true
                    } else if (isMovementKey(event.key)) {
                        if (!event.isAutoRepeat) {
                            held[event.key] = true
                            sendInput()
                        }
                        event.accepted = true
                    }
                }

                Keys.onReleased: function(event) {
                    if (!root.active || !pilot.activeFocus) {
                        event.accepted = false
                        return
                    }

                    if (isMovementKey(event.key)) {
                        if (!event.isAutoRepeat) {
                            delete held[event.key]
                            sendInput()
                        }
                        event.accepted = true
                    }
                }

                TapHandler {
                    onTapped: {
                        if (root.active)
                        {
                            pilot.forceActiveFocus(Qt.MouseFocusReason)
                        }
                    }
                }

                Timer {
                    interval: 50
                    repeat: true
                    running: pilot.activeFocus &&
                             root.active &&
                             root.data.armed

                    onTriggered: {
                        if (Object.keys(pilot.held).length > 0)
                            pilot.sendInput()
                    }
                }

                ColumnLayout {
                    anchors.fill: parent
                    anchors.margins: 20
                    spacing: 12

                    Label {
                        text: "VEHICLE / KEYBOARD"
                        color: "#e7f0ff"
                        font.bold: true
                        font.pixelSize: 17
                    }

                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: pilot.activeFocus && root.active
                              ? "Keyboard active"
                              : "Click this panel to enable movement keys."
                        color: pilot.activeFocus ? "#71e0b0" : "#ffcf7a"
                    }

                    Item {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        Layout.minimumHeight: 150

                        Rectangle {
                            anchors.centerIn: parent
                            width: 110
                            height: 150
                            radius: 25
                            color: "#e9b54c"
                            border.color: "#ffe0a0"
                            border.width: 3

                            rotation: Number(root.data.yaw)

                            Rectangle {
                                width: 40
                                height: 24
                                radius: 8
                                color: "#26394b"
                                anchors.horizontalCenter:
                                    parent.horizontalCenter
                                y: 12
                            }

                            Repeater {
                                model: 4

                                Rectangle {
                                    width: 28
                                    height: 40
                                    radius: 8
                                    color: "#3b526e"

                                    x: index % 2 === 0 ? -18 : 100
                                    y: index < 2 ? 28 : 88
                                }
                            }

                            Label {
                                anchors.centerIn: parent
                                text: "ROV"
                                color: "#172338"
                                font.bold: true
                                font.pixelSize: 20
                            }
                        }
                    }

                    Label {
                        text: "W / S    Forward / backward\n" +
                              "A / D    Left / right\n" +
                              "R / F    Up / down\n" +
                              "Q / E    Turn left / right\n" +
                              "Esc        Disarm while panel is focused"
                        color: "#cbd9ed"
                        lineHeight: 1.5
                    }

                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.WordWrap
                        text: "Depth Hold owns vertical thrust.\n" +
                              "Heading Hold owns turning thrust.\n" +
                              "Other axes remain operator-controlled."
                        color: "#8ca4c4"
                    }

                    Label {
                        text: "Total |thrust|: " +
                              Number(root.data.thrustLoad).toFixed(2)
                        color: "#71e0b0"
                    }
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 14

                Rectangle {
                    Layout.fillWidth: true
                    Layout.preferredHeight: 220

                    color: "#121e30"
                    radius: 12

                    ColumnLayout {
                        anchors.fill: parent
                        anchors.margins: 14

                        RowLayout {
                            Layout.fillWidth: true

                            Label {
                                text: "DEPTH HISTORY"
                                color: "#e7f0ff"
                                font.bold: true
                            }

                            Item {
                                Layout.fillWidth: true
                            }

                            Label {
                                text: "Last 30 s • depth increases downward"
                                color: "#8ca4c4"
                            }
                        }

                        Canvas {
                            id: depthPlot

                            Layout.fillWidth: true
                            Layout.fillHeight: true

                            property var samples: []
                            property real upperDepth: 5.0

                            onWidthChanged: requestPaint()
                            onHeightChanged: requestPaint()

                            onPaint: {
                                const ctx = getContext("2d")
                                ctx.clearRect(0, 0, width, height)

                                const left = 48
                                const top = 12
                                const plotWidth = width - left - 12
                                const plotHeight = height - top - 24

                                if (plotWidth <= 0 || plotHeight <= 0)
                                    return

                                ctx.font = "11px sans-serif"

                                for (let i = 0; i <= 4; ++i) {
                                    const y = top + i * plotHeight / 4

                                    ctx.strokeStyle = "#293b55"
                                    ctx.beginPath()
                                    ctx.moveTo(left, y)
                                    ctx.lineTo(left + plotWidth, y)
                                    ctx.stroke()

                                    ctx.fillStyle = "#99acc7"
                                    ctx.fillText(
                                        (upperDepth * i / 4).toFixed(1),
                                        3,
                                        y + 4
                                    )
                                }

                                ctx.fillStyle = "#99acc7"
                                ctx.fillText("-30 s", left, height - 3)
                                ctx.fillText("now", width - 30, height - 3)

                                ctx.strokeStyle = "#53cbe8"
                                ctx.lineWidth = 2
                                ctx.beginPath()

                                const now = Date.now()

                                for (let i = 0; i < samples.length; ++i) {
                                    const age =
                                        (now - samples[i].time) / 1000

                                    const x = left +
                                        plotWidth * (1 - age / 30)

                                    const y = top +
                                        plotHeight *
                                        samples[i].depth / upperDepth

                                    if (i === 0)
                                        ctx.moveTo(x, y)
                                    else
                                        ctx.lineTo(x, y)
                                }

                                ctx.stroke()
                            }

                            Timer {
                                interval: 100
                                running: true
                                repeat: true

                                onTriggered: {
                                    const now = Date.now()
                                    const points = depthPlot.samples.slice()

                                    points.push({
                                        time: now,
                                        depth: Number(root.data.depth)
                                    })

                                    while (points.length > 0 &&
                                           now - points[0].time > 30000) {
                                        points.shift()
                                    }

                                    let maximum = 5.0

                                    for (let i = 0; i < points.length; ++i)
                                        maximum = Math.max(
                                            maximum,
                                            points[i].depth * 1.2
                                        )

                                    depthPlot.samples = points
                                    depthPlot.upperDepth = maximum
                                    depthPlot.requestPaint()
                                }
                            }
                        }
                    }
                }

                Rectangle {
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    Layout.minimumHeight: 220

                    color: "#172338"
                    radius: 12
                    clip: true

                    Plugin {
                        id: mapPlugin
                        name: "osm"
                    }

                    Map {
                        id: vehicleMap

                        anchors.fill: parent
                        plugin: mapPlugin
                        zoomLevel: 15
                        copyrightsVisible: true

                        center: QtPositioning.coordinate(
                            root.vehicleLatitude,
                            root.vehicleLongitude
                        )

                        MapQuickItem {
                            coordinate: QtPositioning.coordinate(
                                root.vehicleLatitude,
                                root.vehicleLongitude
                            )

                            anchorPoint.x: 12
                            anchorPoint.y: 12

                            sourceItem: Rectangle {
                                width: 24
                                height: 24
                                radius: 12
                                color: "#ffb454"
                                border.color: "#ffffff"
                                border.width: 3
                            }
                        }
                    }

                    Rectangle {
                        anchors.top: parent.top
                        anchors.left: parent.left
                        anchors.margins: 10

                        width: mapCaption.implicitWidth + 20
                        height: mapCaption.implicitHeight + 14

                        radius: 6
                        color: "#dc121e30"

                        Label {
                            id: mapCaption
                            anchors.centerIn: parent
                            text: "OpenStreetMap • simulated position"
                            color: "#ffffff"
                        }
                    }

                    Row {
                        anchors.top: parent.top
                        anchors.right: parent.right
                        anchors.margins: 10
                        spacing: 4

                        Button {
                            text: "+"
                            onClicked: vehicleMap.zoomLevel =
                                Math.min(
                                    vehicleMap.maximumZoomLevel,
                                    vehicleMap.zoomLevel + 1
                                )
                        }

                        Button {
                            text: "−"
                            onClicked: vehicleMap.zoomLevel =
                                Math.max(
                                    vehicleMap.minimumZoomLevel,
                                    vehicleMap.zoomLevel - 1
                                )
                        }
                    }

                    Rectangle {
                        anchors.centerIn: parent
                        width: parent.width * 0.8
                        height: mapError.implicitHeight + 24
                        radius: 8
                        color: "#ee172338"

                        visible: vehicleMap.error !== Map.NoError

                        Label {
                            id: mapError

                            anchors.fill: parent
                            anchors.margins: 12
                            wrapMode: Text.WordWrap
                            color: "#ffcf7a"

                            text: "Map initialization/provider error: " +
                                  vehicleMap.errorString +
                                  "\nVehicle simulation remains available."
                        }
                    }
                }
            }
        }

        Label {
            Layout.fillWidth: true
            color: "#8ca4c4"
            wrapMode: Text.WordWrap

            text: "Simulation only | " +
                  "Disarmed = zero thrust | " +
                  "Manual input timeout = 1 s | " +
                  "Map tiles require network access"
        }
    }

    PointHandler {
        parent: root.contentItem
        target: null
        acceptedButtons: Qt.LeftButton

        onActiveChanged: {
            if (!active || !pilot.activeFocus)
                return
            
            const positionInPilot = pilot.mapFromItem(
                root.contentItem,
                point.position.x,
                point.position.y
            )

            const insidePilot = 
                positionInPilot.x >= 0 &&
                positionInPilot.y >= 0 &&
                positionInPilot.x < pilot.width &&
                positionInPilot.y < pilot.height
            
            if (!insidePilot) {
                root.disableKeyboardControl()
            }
        }
    }

    // Component.onCompleted: station.setTargets(
    //     depthTarget.value,
    //     headingTarget.value
    // )
}