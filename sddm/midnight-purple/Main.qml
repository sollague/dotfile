import QtQuick
import QtQuick.Effects
import SddmComponents 2.0

Rectangle {
    id: root
    width: 1280
    height: 720
    color: cfgBackgroundColor

    readonly property string cfgBackground: config.Background || "background.png"
    readonly property bool cfgBlurEnabled: (config.BlurEnabled !== undefined) ? (String(config.BlurEnabled).toLowerCase() === "true") : true
    readonly property real cfgBlurStrength: config.BlurStrength ? Number(config.BlurStrength) : 0.65
    readonly property int cfgBlurMax: config.BlurMax ? Number(config.BlurMax) : 48
    readonly property real cfgDimOpacity: config.DimOpacity ? Number(config.DimOpacity) : 0.48
    readonly property string cfgFont: config.FontFamily || "Adwaita Sans"
    readonly property string cfgBackgroundColor: config.BackgroundColor || "#0e0b16"
    readonly property string cfgSurfaceColor: config.SurfaceColor || "#d913111c"
    readonly property string cfgInputBgColor: config.InputBgColor || "#cc1e1a2d"
    readonly property string cfgBorderColor: config.BorderColor || "#4dc084fc"
    readonly property string cfgBorderIdleColor: config.BorderIdleColor || "#3b2d54"
    readonly property string cfgAccentColor: config.AccentColor || "#a855f7"
    readonly property string cfgAccentHoverColor: config.AccentHoverColor || "#c084fc"
    readonly property string cfgTextColor: config.TextColor || "#e5ddf2"
    readonly property string cfgSubtextColor: config.SubtextColor || "#988bb4"
    readonly property string cfgErrorColor: config.ErrorColor || "#fb7185"
    readonly property string cfgSuccessColor: config.SuccessColor || "#4ade80"

    property int sessionIndex: (sessionModel && sessionModel.lastIndex >= 0) ? sessionModel.lastIndex : 0
    property string currentSessionName: ""
    property bool sessionMenuOpen: false
    property date now: new Date()

    function updateSessionName() {
        if (!sessionModel || sessionModel.rowCount() === 0) {
            currentSessionName = "Sesión"
            return
        }
        var idx = Math.max(0, Math.min(sessionIndex, sessionModel.rowCount() - 1))
        sessionIndex = idx
        var modelIdx = sessionModel.index(idx, 0)
        var nameVal = sessionModel.data(modelIdx, Qt.UserRole + 4)
        if (!nameVal)
            nameVal = sessionModel.data(modelIdx, Qt.DisplayRole)
        currentSessionName = nameVal ? String(nameVal) : "Sesión"
    }

    function attemptLogin() {
        if (userInput.text.trim().length === 0) {
            statusText.color = cfgErrorColor
            statusText.text = "Ingresa tu usuario"
            userInput.forceActiveFocus()
            return
        }
        statusText.color = cfgSubtextColor
        statusText.text = "Iniciando sesión..."
        sddm.login(userInput.text, passwordInput.text, sessionIndex)
    }

    Timer {
        interval: 1000
        running: true
        repeat: true
        onTriggered: root.now = new Date()
    }

    Connections {
        target: sddm

        function onLoginSucceeded() {
            statusText.color = cfgSuccessColor
            statusText.text = "Acceso correcto"
        }

        function onLoginFailed() {
            passwordInput.text = ""
            statusText.color = cfgErrorColor
            statusText.text = "Usuario o contraseña incorrectos"
            passwordInput.forceActiveFocus()
        }

        function onInformationMessage(message) {
            statusText.color = cfgErrorColor
            statusText.text = message
        }
    }

    // Fondo con desenfoque sutil nativo Qt6
    Image {
        id: wallpaper
        anchors.fill: parent
        source: Qt.resolvedUrl(cfgBackground)
        fillMode: Image.PreserveAspectCrop
        smooth: true
        asynchronous: false
        visible: !cfgBlurEnabled
    }

    MultiEffect {
        anchors.fill: wallpaper
        source: wallpaper
        visible: cfgBlurEnabled && wallpaper.status === Image.Ready
        blurEnabled: true
        blur: cfgBlurStrength
        blurMax: cfgBlurMax
        autoPaddingEnabled: false
    }

    // Capa oscura elegante para legibilidad
    Rectangle {
        anchors.fill: parent
        color: cfgBackgroundColor
        opacity: cfgDimOpacity
    }

    // Clic fuera del menú de sesiones lo cierra
    MouseArea {
        anchors.fill: parent
        onClicked: root.sessionMenuOpen = false
    }

    // Reloj y fecha minimalistas arriba
    Column {
        anchors.top: parent.top
        anchors.topMargin: Math.max(48, parent.height * 0.10)
        anchors.horizontalCenter: parent.horizontalCenter
        spacing: 6

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatTime(root.now, "HH:mm")
            color: cfgTextColor
            font.family: cfgFont
            font.pixelSize: 64
            font.weight: Font.DemiBold
        }

        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: Qt.formatDate(root.now, "dddd, d 'de' MMMM")
            color: cfgSubtextColor
            font.family: cfgFont
            font.pixelSize: 15
            font.capitalization: Font.Capitalize
        }
    }

    // Tarjeta de acceso oscura minimalista
    Rectangle {
        id: loginCard
        width: 370
        height: cardContent.implicitHeight + 56
        anchors.centerIn: parent
        anchors.verticalCenterOffset: 24
        radius: 18
        color: cfgSurfaceColor
        border.width: 1
        border.color: cfgBorderColor

        Column {
            id: cardContent
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            anchors.margins: 28
            spacing: 16

            // Avatar minimalista con inicial
            Rectangle {
                width: 64
                height: 64
                radius: 32
                anchors.horizontalCenter: parent.horizontalCenter
                color: cfgInputBgColor
                border.width: 2
                border.color: cfgAccentColor

                Text {
                    anchors.centerIn: parent
                    text: userInput.text.length > 0 ? userInput.text.charAt(0).toUpperCase() : "U"
                    color: cfgAccentHoverColor
                    font.family: cfgFont
                    font.pixelSize: 26
                    font.bold: true
                }
            }

            // Campo Usuario
            Column {
                width: parent.width
                spacing: 6

                Text {
                    text: "USUARIO"
                    color: cfgSubtextColor
                    font.family: cfgFont
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 1.2
                }

                Rectangle {
                    width: parent.width
                    height: 42
                    radius: 10
                    color: cfgInputBgColor
                    border.width: 1
                    border.color: userInput.activeFocus ? cfgAccentHoverColor : cfgBorderIdleColor

                    TextInput {
                        id: userInput
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        color: cfgTextColor
                        selectionColor: cfgAccentColor
                        selectedTextColor: cfgTextColor
                        font.family: cfgFont
                        font.pixelSize: 14
                        clip: true
                        text: userModel ? userModel.lastUser : ""
                        KeyNavigation.tab: passwordInput
                        Keys.onReturnPressed: passwordInput.forceActiveFocus()
                        Keys.onEnterPressed: passwordInput.forceActiveFocus()
                    }
                }
            }

            // Campo Contraseña
            Column {
                width: parent.width
                spacing: 6

                Text {
                    text: "CONTRASEÑA"
                    color: cfgSubtextColor
                    font.family: cfgFont
                    font.pixelSize: 11
                    font.bold: true
                    font.letterSpacing: 1.2
                }

                Rectangle {
                    width: parent.width
                    height: 42
                    radius: 10
                    color: cfgInputBgColor
                    border.width: 1
                    border.color: passwordInput.activeFocus ? cfgAccentHoverColor : cfgBorderIdleColor

                    TextInput {
                        id: passwordInput
                        anchors.fill: parent
                        anchors.leftMargin: 14
                        anchors.rightMargin: 14
                        verticalAlignment: TextInput.AlignVCenter
                        color: cfgTextColor
                        selectionColor: cfgAccentColor
                        selectedTextColor: cfgTextColor
                        font.family: cfgFont
                        font.pixelSize: 14
                        echoMode: TextInput.Password
                        passwordCharacter: "•"
                        clip: true
                        KeyNavigation.backtab: userInput
                        KeyNavigation.tab: loginBtn
                        Keys.onReturnPressed: root.attemptLogin()
                        Keys.onEnterPressed: root.attemptLogin()
                    }

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 14
                        text: "••••••••"
                        color: cfgSubtextColor
                        opacity: 0.45
                        font.family: cfgFont
                        font.pixelSize: 14
                        visible: passwordInput.text.length === 0
                    }
                }
            }

            // Mensaje de estado
            Text {
                id: statusText
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                font.family: cfgFont
                font.pixelSize: 12
                color: cfgSubtextColor
                text: ""
                visible: text.length > 0
            }

            // Botón Iniciar sesión
            Rectangle {
                id: loginBtn
                width: parent.width
                height: 42
                radius: 10
                color: loginMouse.pressed ? "#7c3aed" : (loginMouse.containsMouse || loginBtn.activeFocus ? cfgAccentHoverColor : cfgAccentColor)
                focus: false
                KeyNavigation.backtab: passwordInput
                KeyNavigation.tab: userInput
                Keys.onReturnPressed: root.attemptLogin()
                Keys.onEnterPressed: root.attemptLogin()
                Keys.onSpacePressed: root.attemptLogin()

                Text {
                    anchors.centerIn: parent
                    text: "Iniciar sesión"
                    color: "#0e0b16"
                    font.family: cfgFont
                    font.pixelSize: 14
                    font.bold: true
                }

                MouseArea {
                    id: loginMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.attemptLogin()
                }
            }
        }
    }

    // Barra inferior: selector de sesión (izq) y energía (der)
    Item {
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: 28
        height: 40

        // Selector de sesión
        Rectangle {
            id: sessionPill
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
            height: 36
            width: Math.max(150, sessionLabel.implicitWidth + 32)
            radius: 10
            color: sessionMouse.containsMouse ? cfgInputBgColor : cfgSurfaceColor
            border.width: 1
            border.color: root.sessionMenuOpen ? cfgAccentHoverColor : cfgBorderIdleColor

            Text {
                id: sessionLabel
                anchors.centerIn: parent
                text: "Sesión: " + root.currentSessionName + " ▾"
                color: cfgTextColor
                font.family: cfgFont
                font.pixelSize: 12
            }

            MouseArea {
                id: sessionMouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onClicked: root.sessionMenuOpen = !root.sessionMenuOpen
            }
        }

        // Menú desplegable de sesiones
        Rectangle {
            visible: root.sessionMenuOpen && sessionModel && sessionModel.rowCount() > 0
            anchors.left: sessionPill.left
            anchors.bottom: sessionPill.top
            anchors.bottomMargin: 8
            width: 220
            height: Math.min(220, (sessionModel ? sessionModel.rowCount() : 0) * 36 + 12)
            radius: 12
            color: cfgSurfaceColor
            border.width: 1
            border.color: cfgBorderColor
            z: 50

            ListView {
                anchors.fill: parent
                anchors.margins: 6
                clip: true
                model: sessionModel
                delegate: Rectangle {
                    width: ListView.view.width
                    height: 36
                    radius: 8
                    color: itemMouse.containsMouse ? cfgInputBgColor : (index === root.sessionIndex ? "#33a855f7" : "transparent")

                    Text {
                        anchors.verticalCenter: parent.verticalCenter
                        anchors.left: parent.left
                        anchors.leftMargin: 12
                        anchors.right: parent.right
                        anchors.rightMargin: 12
                        elide: Text.ElideRight
                        text: model.name
                        color: index === root.sessionIndex ? cfgAccentHoverColor : cfgTextColor
                        font.family: cfgFont
                        font.pixelSize: 12
                        font.bold: index === root.sessionIndex
                    }

                    MouseArea {
                        id: itemMouse
                        anchors.fill: parent
                        hoverEnabled: true
                        cursorShape: Qt.PointingHandCursor
                        onClicked: {
                            root.sessionIndex = index
                            root.currentSessionName = model.name
                            root.sessionMenuOpen = false
                            passwordInput.forceActiveFocus()
                        }
                    }
                }
            }
        }

        // Botones de energía
        Row {
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            spacing: 10

            Rectangle {
                visible: sddm.canSuspend
                height: 36
                width: suspendTxt.implicitWidth + 28
                radius: 10
                color: suspendMouse.containsMouse ? cfgInputBgColor : cfgSurfaceColor
                border.width: 1
                border.color: suspendMouse.containsMouse ? cfgAccentHoverColor : cfgBorderIdleColor

                Text {
                    id: suspendTxt
                    anchors.centerIn: parent
                    text: "Suspender"
                    color: cfgTextColor
                    font.family: cfgFont
                    font.pixelSize: 12
                }

                MouseArea {
                    id: suspendMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sddm.suspend()
                }
            }

            Rectangle {
                visible: sddm.canReboot
                height: 36
                width: rebootTxt.implicitWidth + 28
                radius: 10
                color: rebootMouse.containsMouse ? cfgInputBgColor : cfgSurfaceColor
                border.width: 1
                border.color: rebootMouse.containsMouse ? cfgAccentHoverColor : cfgBorderIdleColor

                Text {
                    id: rebootTxt
                    anchors.centerIn: parent
                    text: "Reiniciar"
                    color: cfgTextColor
                    font.family: cfgFont
                    font.pixelSize: 12
                }

                MouseArea {
                    id: rebootMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sddm.reboot()
                }
            }

            Rectangle {
                visible: sddm.canPowerOff
                height: 36
                width: powerTxt.implicitWidth + 28
                radius: 10
                color: powerMouse.containsMouse ? "#4dfb7185" : cfgSurfaceColor
                border.width: 1
                border.color: powerMouse.containsMouse ? cfgErrorColor : cfgBorderIdleColor

                Text {
                    id: powerTxt
                    anchors.centerIn: parent
                    text: "Apagar"
                    color: powerMouse.containsMouse ? cfgErrorColor : cfgTextColor
                    font.family: cfgFont
                    font.pixelSize: 12
                }

                MouseArea {
                    id: powerMouse
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: sddm.powerOff()
                }
            }
        }
    }

    Component.onCompleted: {
        root.updateSessionName()
        if (userInput.text.length === 0)
            userInput.forceActiveFocus()
        else
            passwordInput.forceActiveFocus()
    }
}
