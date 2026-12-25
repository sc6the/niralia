pragma ComponentBehavior: Bound
import QtQuick
import QtQuick.Controls.Basic
import QtQuick.Effects
import QtQuick.Layouts
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland
import Quickshell.Widgets

// The login screen. It runs as its own user and only reads what the desktop published
// for it: colours, wallpaper and a few options.
ShellRoot {
    id: root
    readonly property bool preview: Quickshell.env("NIRALIA_GREETER_PREVIEW") === "1"
    readonly property string look: Quickshell.env("NIRALIA_GREETER_LOOK") || "/var/lib/niralia-greeter/current"
    readonly property string memory: Quickshell.env("NIRALIA_GREETER_MEMORY") || "/var/cache/niralia-greeter/last.json"
    readonly property string run: Quickshell.env("NIRALIA_GREETER_RUN") || "/run/niralia-greeter"
    readonly property var options: read(lookFile.text())
    readonly property var last: read(lastFile.text())
    property var machine: ({sessions: [], users: [], host: "", caps: ""})
    property int layoutIndex: 0
    property var layouts: []

    readonly property color paper: options.paper || "#141c24"
    readonly property color wash: options.wash || "#22303c"
    readonly property color line: options.line || "#57717a"
    readonly property color ink: options.ink || "#e4edf0"
    readonly property color muted: options.muted || "#9fb2ba"
    readonly property color accent: options.accent || "#aac2e9"
    readonly property color second: options.second || accent
    readonly property color danger: options.danger || "#f0a0a0"
    readonly property int radius: options.rounding ?? 8
    readonly property string typeface: Qt.fontFamilies().includes(options.font) ? options.font
        : Qt.fontFamilies().find(name => /Nerd Font Propo$/.test(name)) ?? "monospace"

    property string user: ""
    property int session: 0
    property bool busy: false
    property bool failed: false
    property string status: ""
    // Set when PAM asks for something after the password, such as a one-time code.
    property string prompt: ""
    property bool echo: false
    property string secret: ""
    property bool passwordSent: false
    property bool caps: false
    signal attention()

    function read(text: string): var {
        try { return JSON.parse(text) ?? {}; } catch (error) { return {}; }
    }
    function signIn(name: string, password: string): void {
        if (busy && !prompt)
            return;
        failed = false;
        if (prompt) {
            const answer = password;
            prompt = "";
            status = "Signing in…";
            Greetd.respond(answer);
            return;
        }
        if (!name.trim() || !machine.sessions.length)
            return;
        user = name.trim();
        secret = password;
        passwordSent = false;
        busy = true;
        status = "Signing in…";
        Greetd.createSession(user);
    }
    function stop(message: string): void {
        busy = false;
        failed = true;
        prompt = "";
        secret = "";
        status = message;
        attention();
    }

    // For trying the preview from a script.
    IpcHandler {
        enabled: root.preview
        target: "preview"
        function answer(text: string): void { root.signIn(root.user, text); }
        function state(): string { return JSON.stringify([root.busy, root.failed, root.status, root.prompt]); }
    }

    Connections {
        target: Greetd
        function onAuthMessage(message, error, responseRequired, echoResponse) {
            if (!responseRequired) {
                root.status = message;
                root.failed = error;
            } else if (!root.passwordSent && !echoResponse) {
                root.passwordSent = true;
                Greetd.respond(root.secret);
                root.secret = "";
            } else {
                root.echo = echoResponse;
                root.prompt = message.trim().replace(/:$/, "") || "Answer";
                root.status = "";
                root.attention();
            }
        }
        function onAuthFailure(message) { root.stop("Wrong user name or password."); }
        function onError(error) { root.stop(error); }
        function onReadyToLaunch() {
            const chosen = root.machine.sessions[root.session];
            const keep = {};
            if (root.options.rememberUser !== false) keep.user = root.user;
            if (root.options.rememberSession !== false) keep.session = chosen.id;
            lastFile.setText(JSON.stringify(keep) + "\n");
            if (!root.preview)
                done.setText("");
            root.status = "Starting " + chosen.name + "…";
            Greetd.launch(chosen.command, ["XDG_SESSION_TYPE=wayland", "XDG_CURRENT_DESKTOP=" + chosen.desktop,
                                          "XDG_SESSION_DESKTOP=" + chosen.id, "DESKTOP_SESSION=" + chosen.id], true);
        }
    }

    FileView { id: lookFile; path: root.look + "/greeter.json"; blockLoading: true; printErrors: false }
    FileView { id: lastFile; path: root.memory; blockLoading: true; blockWrites: true; printErrors: false }
    // Tells the start script that this was a login and not a crash.
    FileView { id: done; path: root.preview ? "" : root.run + "/done"; blockWrites: true; printErrors: false }
    FileView { id: faces; path: Quickshell.shellPath("../mascots.json"); blockLoading: true; printErrors: false }
    Process {
        running: true
        command: ["python3", "-I", Quickshell.shellPath("machine.py")]
        stdout: StdioCollector {
            onStreamFinished: {
                root.machine = Object.assign({}, root.machine, root.read(text));
                const names = root.machine.sessions.map(entry => entry.id);
                root.session = Math.max(0, names.includes(root.last.session) ? names.indexOf(root.last.session) : names.indexOf("niri"));
                root.user = root.options.rememberUser !== false && root.last.user || (root.machine.users.length === 1 ? root.machine.users[0].name : "");
                root.attention();
            }
        }
    }
    FileView {
        id: capsFile
        path: root.machine.caps
        printErrors: false
        onLoaded: root.caps = Number(text()) > 0
    }
    Timer { interval: 400; repeat: true; running: !!root.machine.caps; onTriggered: capsFile.reload() }
    Process {
        id: keyboard
        running: true
        command: ["niri", "msg", "--json", "keyboard-layouts"]
        stdout: StdioCollector {
            onStreamFinished: {
                const answer = root.read(text);
                root.layouts = answer.names ?? [];
                root.layoutIndex = answer.current_idx ?? 0;
            }
        }
    }
    Process { id: nextLayout; command: ["niri", "msg", "action", "switch-layout", "next"]; onExited: keyboard.running = true }
    SystemClock { id: clock; precision: SystemClock.Minutes }
    // Tells the start script that a login is possible, so it does not fall back to another login screen.
    Process { id: ready; command: ["touch", root.run + "/ready"] }

    component Label: Text {
        color: root.ink
        textFormat: Text.PlainText
        verticalAlignment: Text.AlignVCenter
        font { family: root.typeface; pixelSize: 15 }
    }
    component Push: Button {
        id: button
        property bool strong: false
        implicitHeight: 38
        horizontalPadding: 14
        contentItem: Label {
            text: button.text
            horizontalAlignment: Text.AlignHCenter
            color: !button.enabled ? root.muted : button.strong ? root.paper : root.ink
            font.bold: button.strong
        }
        background: Rectangle {
            radius: Math.max(0, root.radius - 2)
            color: button.strong ? (!button.enabled ? root.wash : button.hovered || button.down ? root.ink : root.accent)
                                 : Qt.rgba(0, 0, 0, button.down ? .32 : button.hovered ? .22 : 0)
            border.width: button.visualFocus ? 1 : 0
            border.color: button.strong ? root.paper : root.accent
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    // Follows the rounding of the shell: corners get larger with the size of the thing.
    function round(factor: real): real { return radius * factor; }
    readonly property color card: Qt.alpha(wash, .55)

    component Card: Rectangle {
        property bool outerTopLeft: false
        property bool outerTopRight: false
        property bool outerBottomLeft: false
        property bool outerBottomRight: false
        color: root.card
        radius: root.round(1.8)
        topLeftRadius: outerTopLeft ? root.round(3.4) : radius
        topRightRadius: outerTopRight ? root.round(3.4) : radius
        bottomLeftRadius: outerBottomLeft ? root.round(3.4) : radius
        bottomRightRadius: outerBottomRight ? root.round(3.4) : radius
    }
    component Action: Push {
        id: action
        required property string symbol
        required property real u
        Layout.fillWidth: true
        implicitHeight: 48 * u
        contentItem: RowLayout {
            spacing: 12 * action.u
            Label { text: action.symbol; color: root.accent; font.pixelSize: 19 * action.u }
            Label { Layout.fillWidth: true; text: action.text; elide: Text.ElideRight; font.pixelSize: 16 * action.u }
        }
        background: Rectangle {
            radius: root.round(1)
            color: Qt.rgba(0, 0, 0, action.down ? .36 : action.hovered ? .24 : .12)
            border.width: action.visualFocus ? 1 : 0
            border.color: root.accent
        }
    }
    component Ring: Item {
        id: ring
        required property string icon
        required property string name
        property real value: 0
        property color tint: root.accent
        Layout.fillWidth: true
        Layout.fillHeight: true
        readonly property real size: Math.min(width, height)
        Shape {
            anchors.centerIn: parent
            width: ring.size
            height: ring.size
            preferredRendererType: Shape.CurveRenderer
            ShapePath {
                fillColor: "transparent"
                strokeColor: Qt.alpha(ring.tint, .18)
                strokeWidth: ring.size * .09
                capStyle: ShapePath.RoundCap
                PathAngleArc { centerX: ring.size / 2; centerY: ring.size / 2; radiusX: ring.size * .44; radiusY: radiusX; startAngle: 135; sweepAngle: 270 }
            }
            ShapePath {
                fillColor: "transparent"
                strokeColor: ring.tint
                strokeWidth: ring.size * .09
                capStyle: ShapePath.RoundCap
                PathAngleArc {
                    centerX: ring.size / 2; centerY: ring.size / 2; radiusX: ring.size * .44; radiusY: radiusX; startAngle: 135
                    sweepAngle: 270 * Math.max(.005, Math.min(1, ring.value))
                    Behavior on sweepAngle { NumberAnimation { duration: 500; easing.type: Easing.OutCubic } }
                }
            }
        }
        Label { anchors.centerIn: parent; text: ring.icon; color: ring.tint; font.pixelSize: ring.size * .3 }
        Label {
            anchors { horizontalCenter: parent.horizontalCenter; verticalCenter: parent.verticalCenter; verticalCenterOffset: ring.size * .43 }
            text: Math.round(ring.value * 100) + "%"
            font.pixelSize: ring.size * .15
            color: root.muted
            Accessible.name: ring.name + " " + text
        }
    }

    component Screen: Item {
        id: screen
        property bool main: true
        // Everything is measured on a 1080 pixel high screen.
        readonly property real u: Math.max(.55, Math.min(height / 1080, width / 1240))
        // Narrow and upright screens only show the middle column.
        readonly property bool wide: width > height * 1.25
        Component.onCompleted: {
            if (!main)
                return;
            if (!root.preview)
                ready.running = true;
            arrive.start();
        }

        Item {
            anchors.fill: parent
            Rectangle { anchors.fill: parent; color: root.paper }
            Image {
                id: picture
                anchors.fill: parent
                source: "file://" + root.look + "/wallpaper.jpg"
                fillMode: Image.PreserveAspectCrop
                sourceSize.width: 1280
                visible: false
            }
            MultiEffect { anchors.fill: parent; source: picture; autoPaddingEnabled: false; blurEnabled: true; blurMax: 64; blur: 1 }
            Rectangle { anchors.fill: parent; color: Qt.alpha(root.paper, .25) }
        }

        // Starts as a small tile with a lock, which turns and then opens into the whole card.
        Item {
            id: panel
            property real open: 0
            readonly property real tile: 150 * screen.u
            readonly property real fullWidth: (screen.wide ? 1290 : 470) * screen.u
            readonly property real fullHeight: 730 * screen.u
            visible: screen.main
            anchors.centerIn: parent
            width: tile + (fullWidth - tile) * open
            height: tile + (fullHeight - tile) * open
            scale: 0
            rotation: 180

            RectangularShadow { anchors.fill: parent; radius: back.radius; blur: 34; offset.y: 8; color: "#90000000" }
            Rectangle {
                id: back
                anchors.fill: parent
                radius: root.round(4.6)
                color: Qt.alpha(root.paper, Math.max(.6, root.options.opacity ?? .85))
            }
            Label { id: lockIcon; anchors.centerIn: parent; text: "󰌾"; color: root.accent; font.pixelSize: 74 * screen.u }

            SequentialAnimation {
                id: arrive
                ParallelAnimation {
                    NumberAnimation { target: panel; property: "scale"; to: 1; duration: 320; easing.type: Easing.OutBack }
                    NumberAnimation { target: panel; property: "rotation"; to: 360; duration: 380; easing.type: Easing.OutCubic }
                }
                ParallelAnimation {
                    NumberAnimation { target: panel; property: "open"; to: 1; duration: 480; easing { type: Easing.OutBack; overshoot: .7 } }
                    NumberAnimation { target: lockIcon; property: "opacity"; to: 0; duration: 140 }
                    NumberAnimation { target: columns; property: "scale"; from: .6; to: 1; duration: 480; easing.type: Easing.OutCubic }
                    NumberAnimation { target: columns; property: "opacity"; to: 1; duration: 340 }
                }
            }

            RowLayout {
                id: columns
                anchors.centerIn: parent
                width: panel.fullWidth - 48 * screen.u
                height: panel.fullHeight - 48 * screen.u
                opacity: 0
                spacing: 34 * screen.u

                // Left: the computer and the desktops to choose from.
                ColumnLayout {
                    visible: screen.wide
                    Layout.preferredWidth: 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12 * screen.u
                    Card {
                        Layout.fillWidth: true
                        Layout.preferredHeight: 268 * screen.u
                        outerTopLeft: true
                        ColumnLayout {
                            anchors { fill: parent; margins: 24 * screen.u }
                            spacing: 8 * screen.u
                            Label { text: "󰌢  " + root.machine.host; color: root.accent; font { pixelSize: 21 * screen.u; bold: true } Layout.bottomMargin: 6 * screen.u }
                            Repeater {
                                model: root.machine.facts ?? []
                                RowLayout {
                                    id: fact
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Label { Layout.preferredWidth: 84 * screen.u; text: fact.modelData[0]; color: root.accent; font.pixelSize: 15 * screen.u }
                                    Label { Layout.fillWidth: true; text: fact.modelData[1]; elide: Text.ElideRight; font.pixelSize: 15 * screen.u }
                                }
                            }
                            Item { Layout.fillHeight: true }
                            Row {
                                spacing: 9 * screen.u
                                Repeater {
                                    model: [root.accent, root.second, root.danger, root.ink, root.muted, root.line]
                                    Rectangle { required property color modelData; width: 20 * screen.u; height: width; radius: Math.min(width / 2, root.round(1.5)); color: modelData }
                                }
                            }
                        }
                    }
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        outerBottomLeft: true
                        ColumnLayout {
                            anchors { fill: parent; margins: 22 * screen.u }
                            spacing: 8 * screen.u
                            Label { text: "Desktop"; color: root.muted; font.pixelSize: 15 * screen.u }
                            ListView {
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                clip: true
                                spacing: 6 * screen.u
                                boundsBehavior: Flickable.StopAtBounds
                                model: root.machine.sessions
                                delegate: Push {
                                    id: desk
                                    required property var modelData
                                    required property int index
                                    readonly property bool chosen: root.session === index
                                    width: ListView.view.width
                                    implicitHeight: 52 * screen.u
                                    enabled: !root.busy
                                    text: modelData.name
                                    Accessible.checkable: true
                                    Accessible.checked: chosen
                                    onClicked: { root.session = index; password.forceActiveFocus(); }
                                    contentItem: RowLayout {
                                        spacing: 12 * screen.u
                                        Label { text: desk.chosen ? "󰄴" : "󰄰"; color: desk.chosen ? root.paper : root.muted; font.pixelSize: 19 * screen.u }
                                        Label { Layout.fillWidth: true; text: desk.text; elide: Text.ElideRight; color: desk.chosen ? root.paper : root.ink; font { pixelSize: 16 * screen.u; bold: desk.chosen } }
                                    }
                                    background: Rectangle {
                                        radius: desk.chosen ? Math.min(height / 2, root.round(3)) : root.round(1)
                                        color: desk.chosen ? root.accent : Qt.rgba(0, 0, 0, desk.hovered ? .24 : .12)
                                        border.width: desk.visualFocus ? 2 : 0
                                        border.color: root.ink
                                        Behavior on radius { NumberAnimation { duration: 180 } }
                                        Behavior on color { ColorAnimation { duration: 180 } }
                                    }
                                }
                            }
                        }
                    }
                }

                // Middle: clock, picture and password.
                ColumnLayout {
                    id: middle
                    Layout.preferredWidth: 410 * screen.u
                    Layout.maximumWidth: 410 * screen.u
                    Layout.fillHeight: true
                    spacing: 0
                    transform: Translate { id: nudge }
                    SequentialAnimation {
                        id: shake
                        NumberAnimation { target: nudge; property: "x"; to: 10; duration: 45 }
                        NumberAnimation { target: nudge; property: "x"; to: -10; duration: 80 }
                        NumberAnimation { target: nudge; property: "x"; to: 5; duration: 70 }
                        NumberAnimation { target: nudge; property: "x"; to: 0; duration: 60 }
                    }
                    Connections {
                        target: root
                        function onAttention() {
                            if (!username.text) username.text = root.user;
                            password.clear();
                            (username.text ? password : username).forceActiveFocus();
                            if (root.failed) shake.restart();
                        }
                    }

                    Row {
                        id: time
                        readonly property var parts: Qt.formatDateTime(clock.date, root.options.clock24 !== false ? "HH mm" : "h mm ap").split(" ")
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 4 * screen.u
                        spacing: 6 * screen.u
                        Label { text: time.parts[0]; color: root.accent; font { pixelSize: 108 * screen.u; bold: true } }
                        Label { text: ":"; color: root.muted; font { pixelSize: 108 * screen.u; bold: true } }
                        Label { text: time.parts[1]; color: root.second; font { pixelSize: 108 * screen.u; bold: true } }
                        Label { visible: !!text; anchors.baseline: parent.children[0].baseline; text: time.parts[2] ?? ""; color: root.muted; font.pixelSize: 26 * screen.u }
                    }
                    Label {
                        Layout.alignment: Qt.AlignHCenter
                        text: Qt.formatDateTime(clock.date, "dddd • d MMM").toUpperCase()
                        font { pixelSize: 18 * screen.u; bold: true; letterSpacing: 1 }
                    }

                    Item { Layout.fillHeight: true }
                    ClippingRectangle {
                        id: avatar
                        readonly property var face: {
                            const all = root.read(faces.text());
                            return Array.isArray(all) ? all.find(entry => entry.key === root.options.mascotId) ?? all[0] : null;
                        }
                        readonly property bool photo: root.options.picture !== "mascot" && username.known && portrait.status === Image.Ready
                        Layout.alignment: Qt.AlignHCenter
                        Layout.preferredWidth: 196 * screen.u
                        Layout.preferredHeight: Layout.preferredWidth
                        radius: Math.min(width / 2, root.round(14))
                        color: root.card
                        border.width: 3 * screen.u
                        border.color: root.failed ? root.danger : root.busy || password.activeFocus && password.text ? root.accent : "transparent"
                        Behavior on border.color { ColorAnimation { duration: 180 } }
                        Image {
                            id: portrait
                            anchors.fill: parent
                            source: root.options.picture === "mascot" ? "" : "file://" + root.look + "/face.jpg"
                            fillMode: Image.PreserveAspectCrop
                            sourceSize.width: 512
                            visible: avatar.photo
                        }
                        Label {
                            anchors.centerIn: parent
                            visible: !avatar.photo && !!avatar.face
                            horizontalAlignment: Text.AlignHCenter
                            lineHeight: .8
                            // It looks away while the password is typed.
                            text: !avatar.face ? "" : (avatar.face.ears ? avatar.face.ears + "\n" : "")
                                + (root.failed ? avatar.face.surprised : root.busy ? avatar.face.tired : password.text ? avatar.face.closed : avatar.face.rest)
                            color: root.failed ? root.danger : root.accent
                            font { pixelSize: 34 * screen.u; bold: true }
                        }
                    }
                    TextField {
                        id: username
                        Layout.alignment: Qt.AlignHCenter
                        Layout.topMargin: 12 * screen.u
                        Layout.preferredWidth: 280 * screen.u
                        horizontalAlignment: Text.AlignHCenter
                        placeholderText: "User name"
                        placeholderTextColor: root.muted
                        Accessible.name: placeholderText
                        readOnly: root.busy
                        // The name and picture belong to the person who set up this look.
                        readonly property bool known: text === root.options.user
                        readonly property string shownName: known ? root.options.name ?? "" : ""
                        readonly property bool named: !!shownName && !activeFocus
                        color: named ? "transparent" : root.ink
                        Label { anchors.centerIn: parent; width: parent.width; visible: username.named; text: username.shownName; horizontalAlignment: Text.AlignHCenter; elide: Text.ElideRight; font: username.font }
                        selectionColor: root.accent
                        selectedTextColor: root.paper
                        font { family: root.typeface; pixelSize: 20 * screen.u; bold: true }
                        background: Rectangle { radius: root.round(1); color: Qt.rgba(0, 0, 0, username.activeFocus ? .25 : username.hovered ? .12 : 0) }
                        onAccepted: password.forceActiveFocus()
                    }
                    Item { Layout.fillHeight: true }

                    Rectangle {
                        id: pill
                        Layout.fillWidth: true
                        Layout.preferredHeight: 60 * screen.u
                        radius: Math.min(height / 2, root.round(4))
                        color: root.card
                        border.width: password.activeFocus ? 1 : 0
                        border.color: Qt.alpha(root.failed ? root.danger : root.accent, .7)
                        Label {
                            id: state
                            anchors { left: parent.left; leftMargin: 20 * screen.u; verticalCenter: parent.verticalCenter }
                            text: root.busy && !root.prompt ? "󰑓" : root.failed ? "󰍁" : root.caps ? "󰘲" : "󰌾"
                            color: root.failed ? root.danger : root.muted
                            font.pixelSize: 22 * screen.u
                            RotationAnimation on rotation {
                                running: root.busy && !root.prompt
                                from: 0; to: 360; duration: 900; loops: Animation.Infinite
                                onStopped: state.rotation = 0
                            }
                        }
                        TextField {
                            id: password
                            readonly property bool plain: !!root.prompt && root.echo
                            anchors { left: state.right; right: go.left; top: parent.top; bottom: parent.bottom; margins: 8 * screen.u }
                            horizontalAlignment: Text.AlignHCenter
                            Accessible.name: hintText.text
                            echoMode: plain ? TextInput.Normal : TextInput.Password
                            inputMethodHints: Qt.ImhHiddenText | Qt.ImhSensitiveData | Qt.ImhNoPredictiveText
                            readOnly: root.busy && !root.prompt
                            // Drawn as dots below.
                            color: plain ? root.ink : "transparent"
                            selectionColor: plain ? root.accent : "transparent"
                            selectedTextColor: plain ? root.paper : "transparent"
                            cursorDelegate: Item {}
                            font { family: root.typeface; pixelSize: 17 * screen.u }
                            background: Item {}
                            onTextEdited: root.failed = false
                            onAccepted: { root.signIn(username.text, text); clear(); }
                        }
                        // Qt hides a centred placeholder as soon as the field has the focus.
                        Label {
                            id: hintText
                            anchors.centerIn: password
                            visible: !password.length
                            text: root.prompt || (root.busy ? "Signing in…" : "Enter your password")
                            color: root.muted
                            font.pixelSize: 16 * screen.u
                        }
                        Item {
                            anchors.fill: password
                            visible: !password.plain
                            clip: true
                            Row {
                                anchors.verticalCenter: parent.verticalCenter
                                // Long passwords keep their end in view.
                                x: width > parent.width ? parent.width - width : (parent.width - width) / 2
                                spacing: 7 * screen.u
                                Behavior on x { NumberAnimation { duration: 130; easing.type: Easing.OutCubic } }
                                Repeater {
                                    model: password.length
                                    Rectangle {
                                        id: dot
                                        width: 13 * screen.u
                                        height: width
                                        radius: Math.min(width / 2, root.round(1))
                                        color: password.selectedText ? root.accent : root.ink
                                        scale: 0
                                        Component.onCompleted: scale = 1
                                        Behavior on scale { NumberAnimation { duration: 190; easing.type: Easing.OutBack } }
                                    }
                                }
                            }
                        }
                        Button {
                            id: go
                            readonly property bool usable: password.length > 0 && !password.readOnly
                            anchors { right: parent.right; rightMargin: 8 * screen.u; verticalCenter: parent.verticalCenter }
                            width: 44 * screen.u
                            height: width
                            Accessible.name: root.prompt ? "Continue" : "Sign in"
                            onClicked: password.accepted()
                            background: Rectangle {
                                radius: go.usable ? Math.min(height / 2, root.round(3)) : Math.min(height / 2, root.round(1.5))
                                color: go.usable ? (go.hovered || go.down ? root.ink : root.accent) : Qt.rgba(0, 0, 0, .16)
                                border.width: go.visualFocus ? 2 : 0
                                border.color: root.ink
                                Behavior on color { ColorAnimation { duration: 160 } }
                            }
                            contentItem: Label { text: "󰁔"; horizontalAlignment: Text.AlignHCenter; color: go.usable ? root.paper : root.muted; font.pixelSize: 21 * screen.u }
                            HoverHandler { cursorShape: Qt.PointingHandCursor }
                        }
                    }
                    Label {
                        Layout.fillWidth: true
                        Layout.topMargin: 8 * screen.u
                        Layout.preferredHeight: 36 * screen.u
                        text: root.status || (root.caps ? "Caps Lock is on." : "")
                        horizontalAlignment: Text.AlignHCenter
                        wrapMode: Text.Wrap
                        color: root.failed ? root.danger : root.muted
                        font.pixelSize: 14 * screen.u
                    }
                    // The side columns hold these on wide screens.
                    Row {
                        visible: !screen.wide
                        Layout.alignment: Qt.AlignHCenter
                        spacing: 4
                        Push { text: "󰍹"; Accessible.name: "Next desktop"; onClicked: { root.session = (root.session + 1) % Math.max(1, root.machine.sessions.length); root.status = root.machine.sessions[root.session].name; } }
                        Push { text: "󰒲"; Accessible.name: "Suspend"; onClicked: root.power("suspend") }
                        Push { text: "󰜉"; Accessible.name: "Restart"; onClicked: root.power("reboot") }
                        Push { text: "󰐥"; Accessible.name: "Shut down"; onClicked: root.power("poweroff") }
                    }
                }

                // Right: how the computer is doing, and power.
                ColumnLayout {
                    visible: screen.wide
                    Layout.preferredWidth: 1
                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    spacing: 12 * screen.u
                    Card {
                        Layout.fillWidth: true
                        Layout.fillHeight: true
                        outerTopRight: true
                        GridLayout {
                            anchors { fill: parent; margins: 24 * screen.u }
                            columns: 2
                            uniformCellWidths: true
                            uniformCellHeights: true
                            columnSpacing: 16 * screen.u
                            rowSpacing: 16 * screen.u
                            Ring { icon: "󰍛"; name: "Processor"; value: root.load; tint: root.accent }
                            Ring { icon: "󰘚"; name: "Memory"; value: root.used; tint: root.second }
                            Ring { icon: "󰋊"; name: "Disk"; value: root.machine.disk ?? 0; tint: root.muted }
                            Ring { icon: "󰁹"; name: "Battery"; visible: !!root.machine.battery; value: root.charge; tint: root.charge < .2 ? root.danger : root.accent }
                        }
                    }
                    Card {
                        Layout.fillWidth: true
                        Layout.preferredHeight: actions.implicitHeight + 44 * screen.u
                        outerBottomRight: true
                        ColumnLayout {
                            id: actions
                            anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter; margins: 22 * screen.u }
                            spacing: 6 * screen.u
                            Action { u: screen.u; visible: root.layouts.length > 1; symbol: "󰌌"; text: root.layouts[root.layoutIndex] ?? ""; onClicked: nextLayout.running = true }
                            Action { u: screen.u; symbol: "󰒲"; text: "Suspend"; onClicked: root.power("suspend") }
                            Action { u: screen.u; symbol: "󰜉"; text: "Restart"; onClicked: root.power("reboot") }
                            Action { u: screen.u; symbol: "󰐥"; text: "Shut down"; onClicked: root.power("poweroff") }
                        }
                    }
                }
            }
        }
    }

    property real load: 0
    property real used: 0
    property real charge: 0
    property var ticks: [0, 0]
    FileView {
        id: cpuFile
        path: "/proc/stat"
        onLoaded: {
            const now = text().split("\n")[0].trim().split(/\s+/).slice(1, 9).map(Number);
            const total = now.reduce((sum, value) => sum + value, 0), idle = now[3] + now[4];
            if (root.ticks[0] && total > root.ticks[0])
                root.load = 1 - (idle - root.ticks[1]) / (total - root.ticks[0]);
            root.ticks = [total, idle];
        }
    }
    FileView {
        id: memoryFile
        path: "/proc/meminfo"
        onLoaded: {
            const value = name => Number(text().match(new RegExp(name + ":\\s+(\\d+)"))?.[1] ?? 0);
            root.used = 1 - value("MemAvailable") / Math.max(1, value("MemTotal"));
        }
    }
    FileView { id: batteryFile; path: root.machine.battery ?? ""; printErrors: false; onLoaded: root.charge = Number(text()) / 100 }
    Timer {
        interval: 2000
        repeat: true
        running: true
        onTriggered: { cpuFile.reload(); memoryFile.reload(); if (root.machine.battery) batteryFile.reload(); }
    }

    function power(action: string): void {
        if (preview) status = "Preview: " + action;
        else Quickshell.execDetached(["systemctl", action]);
    }

    Variants {
        model: root.preview ? [] : Quickshell.screens
        delegate: PanelWindow {
            id: panelWindow
            required property ShellScreen modelData
            screen: modelData
            anchors { top: true; bottom: true; left: true; right: true }
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: view.main ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
            WlrLayershell.namespace: "niralia-greeter"
            Screen { id: view; anchors.fill: parent; main: panelWindow.modelData === Quickshell.screens[0] }
        }
    }
    LazyLoader {
        active: root.preview
        FloatingWindow {
            title: "Niralia login preview"
            implicitWidth: 1440
            implicitHeight: 830
            onVisibleChanged: if (!visible) Qt.quit()
            Screen { anchors.fill: parent }
        }
    }
}
