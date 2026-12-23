//@ pragma UseQApplication
//@ pragma AppId papa-mosca-manager
//@ pragma Env QT_QUICK_CONTROLS_STYLE=Basic
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Window
import Quickshell
import Quickshell.Io

ShellRoot {
    id: root
    readonly property string binary: Quickshell.env("PAPA_MOSCA_BIN") || "papa-mosca"
    property var apps: []
    property string query: ""
    property string activeName: ""
    property string mode: "create"
    property string notice: ""
    property bool failed: false
    readonly property color bg: "#101318"
    readonly property color panel: "#191d24"
    readonly property color elevated: "#222731"
    readonly property color line: "#313743"
    readonly property color text: "#edf0f4"
    readonly property color muted: "#9da6b5"
    readonly property color accent: "#c6eb82"

    function refresh() { if (!load.running) load.running = true }
    function action(args) {
        if (runner.running) return
        notice = ""
        runner.command = [binary].concat(args)
        runner.running = true
    }
    function showForm(name) {
        notice = ""
        failed = false
        activeName = name || ""
        mode = name ? "edit" : "create"
        let current = apps.find(a => a.name === name) || {}
        nameInput.text = current.name || ""
        urlInput.text = current.url || ""
        iconInput.text = current.icon === "web-browser" ? "" : (current.icon || "")
        widthInput.text = String(current.width || 1200)
        heightInput.text = String(current.height || 800)
        form.open()
    }
    Component.onCompleted: refresh()

    Process {
        id: load
        command: [root.binary, "--list-json"]
        stdout: StdioCollector { id: listOutput }
        stderr: StdioCollector { id: listError }
        onExited: code => {
            if (code !== 0) { root.failed = true; root.notice = listError.text || "Não foi possível carregar os aplicativos."; return }
            try {
                const data = JSON.parse(listOutput.text)
                root.apps = Object.keys(data).sort((a,b) => a.localeCompare(b)).map(name => Object.assign({name: name}, data[name]))
            } catch(e) { root.failed = true; root.notice = "Não foi possível ler os aplicativos: " + e }
        }
    }
    Process {
        id: runner
        stdout: StdioCollector { id: actionOutput }
        stderr: StdioCollector { id: actionError }
        onExited: code => {
            root.failed = code !== 0
            root.notice = code === 0 ? "Alterações salvas." : (actionError.text.trim() || actionOutput.text.trim() || "Não foi possível concluir a operação.")
            if (code === 0) { form.close(); confirmRemove.close(); root.refresh() }
        }
    }

    Window {
        id: window
        width: 1000; height: 700; minimumWidth: 700; minimumHeight: 620
        visible: true; title: "Papa Mosca"; color: root.bg
        onClosing: Qt.quit()

        component PillButton: Button {
            id: button
            property bool primary: false
            property bool danger: false
            implicitHeight: 40
            leftPadding: 16; rightPadding: 16
            contentItem: Text { text: button.text; color: button.primary ? "#17200b" : button.danger ? "#ffb4ab" : root.text; font.pixelSize: 13; font.weight: Font.DemiBold; horizontalAlignment: Text.AlignHCenter; verticalAlignment: Text.AlignVCenter }
            background: Rectangle { radius: 12; color: button.primary ? (button.hovered ? "#d7f6a0" : root.accent) : (button.hovered ? "#333a47" : root.elevated); border.color: button.primary ? "transparent" : root.line; border.width: 1 }
        }
        component Field: TextField {
            id: field
            implicitHeight: 44; color: root.text; selectionColor: root.accent; selectedTextColor: root.bg
            placeholderTextColor: "#737d8c"; leftPadding: 13; rightPadding: 13; font.pixelSize: 14
            background: Rectangle { radius: 10; color: "#11151b"; border.width: 1; border.color: field.activeFocus ? root.accent : root.line }
        }
        component LabelText: Text { color: root.muted; font.pixelSize: 12; font.weight: Font.Medium }

        RowLayout {
            anchors.fill: parent; spacing: 0
            Rectangle {
                Layout.fillHeight: true; Layout.preferredWidth: 210; color: "#171b22"
                ColumnLayout {
                    anchors.fill: parent; anchors.margins: 22; spacing: 0
                    RowLayout {
                        spacing: 10
                        Image {
                            Layout.preferredWidth: 40; Layout.preferredHeight: 40
                            fillMode: Image.PreserveAspectFit
                            source: "file://" + Quickshell.env("PAPA_MOSCA_LOGO")
                        }
                        Column { spacing: 1
                            Text { text: "PAPA MOSCA"; color: root.text; font.pixelSize: 13; font.bold: true; font.letterSpacing: 1 }
                            Text { text: "web apps"; color: root.muted; font.pixelSize: 11 }
                        }
                    }
                    Item { Layout.preferredHeight: 44 }
                    LabelText { text: "BIBLIOTECA"; font.letterSpacing: 1.3; font.pixelSize: 10 }
                    Item { Layout.preferredHeight: 12 }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: 42; radius: 11; color: "#303a2c"
                        Text { anchors.verticalCenter: parent.verticalCenter; x: 13; text: "▦   Meus aplicativos"; color: root.accent; font.pixelSize: 13; font.bold: true }
                    }
                    Item { Layout.fillHeight: true }
                    Rectangle { Layout.fillWidth: true; Layout.preferredHeight: info.implicitHeight + 26; radius: 14; color: "#22272d"
                        Text { id: info; anchors.left: parent.left; anchors.right: parent.right; anchors.verticalCenter: parent.verticalCenter; anchors.leftMargin: 13; anchors.rightMargin: 13; text: "Seus sites favoritos,\nsempre por perto."; color: root.muted; font.pixelSize: 12; lineHeight: 1.35; wrapMode: Text.WordWrap }
                    }
                }
            }
            ColumnLayout {
                Layout.fillWidth: true; Layout.fillHeight: true; Layout.margins: 34; spacing: 0
                RowLayout {
                    Layout.fillWidth: true
                    ColumnLayout { spacing: 5
                        Text { text: "Sua biblioteca"; color: root.text; font.pixelSize: 27; font.bold: true }
                        Text { text: "Todos os seus sites, em um só lugar."; color: root.muted; font.pixelSize: 13 }
                    }
                    Item { Layout.fillWidth: true }
                    PillButton { text: "+  Novo aplicativo"; primary: true; onClicked: root.showForm("") }
                }
                Item { Layout.preferredHeight: 30 }
                Field {
                    id: search
                    Layout.fillWidth: true
                    leftPadding: 42
                    placeholderText: "Buscar aplicativos"
                    onTextChanged: root.query = text.toLowerCase()

                    Canvas {
                        width: 18; height: 18
                        anchors.left: parent.left; anchors.leftMargin: 14
                        anchors.verticalCenter: parent.verticalCenter
                        onPaint: {
                            const ctx = getContext("2d")
                            ctx.reset()
                            ctx.strokeStyle = "#9da6b5"
                            ctx.lineWidth = 1.7
                            ctx.lineCap = "round"
                            ctx.beginPath()
                            ctx.arc(7.5, 7.5, 5, 0, 2 * Math.PI)
                            ctx.moveTo(11.2, 11.2)
                            ctx.lineTo(15.5, 15.5)
                            ctx.stroke()
                        }
                    }
                }
                Item { Layout.preferredHeight: 26 }
                RowLayout { Layout.fillWidth: true
                    Text { text: "APLICATIVOS"; color: root.muted; font.pixelSize: 10; font.bold: true; font.letterSpacing: 1.3 }
                    Item { Layout.fillWidth: true }
                    Text { text: root.apps.length + (root.apps.length === 1 ? " aplicativo" : " aplicativos"); color: root.muted; font.pixelSize: 12 }
                }
                Item { Layout.preferredHeight: 12 }
                Rectangle {
                    Layout.fillWidth: true; Layout.fillHeight: true; radius: 18; color: root.panel; border.color: root.line
                    Text { anchors.centerIn: parent; visible: list.count === 0; text: root.query ? "Nenhum aplicativo encontrado." : "Sua biblioteca está vazia.\nAdicione seu primeiro aplicativo para começar."; color: root.muted; font.pixelSize: 14; horizontalAlignment: Text.AlignHCenter; lineHeight: 1.5 }
                    ListView {
                        id: list; anchors.fill: parent; anchors.margins: 8; clip: true; spacing: 3
                        model: root.apps.filter(a => !root.query || a.name.toLowerCase().includes(root.query) || a.url.toLowerCase().includes(root.query))
                        delegate: Rectangle {
                            required property var modelData
                            width: list.width; height: 77; radius: 12; color: hover.hovered ? "#242a33" : "transparent"
                            HoverHandler { id: hover }
                            RowLayout { anchors.fill: parent; anchors.leftMargin: 12; anchors.rightMargin: 12; spacing: 14
                                Rectangle { Layout.preferredWidth: 44; Layout.preferredHeight: 44; radius: 14; color: "#343d35"
                                    Image { id: appIcon; anchors.centerIn: parent; width: 30; height: 30; fillMode: Image.PreserveAspectFit
                                        source: modelData.icon && modelData.icon.charAt(0) === "/" ? "file://" + modelData.icon : Quickshell.iconPath(modelData.icon && modelData.icon !== "web-browser" ? modelData.icon : "papa-mosca-" + modelData.name.toLowerCase(), true)
                                        asynchronous: true
                                    }
                                    Text { anchors.centerIn: parent; visible: appIcon.status !== Image.Ready; text: modelData.name.charAt(0).toUpperCase(); color: root.accent; font.pixelSize: 20; font.bold: true }
                                }
                                ColumnLayout { Layout.fillWidth: true; spacing: 4
                                    Text { Layout.fillWidth: true; text: modelData.name; color: root.text; font.pixelSize: 14; font.bold: true; elide: Text.ElideRight }
                                    Text { Layout.fillWidth: true; text: modelData.url; color: root.muted; font.pixelSize: 12; elide: Text.ElideRight }
                                }
                                PillButton { text: "Abrir ↗"; onClicked: Quickshell.execDetached([root.binary, "--run", modelData.name]) }
                                PillButton { text: "Editar"; onClicked: root.showForm(modelData.name) }
                                PillButton { text: "✕"; danger: true; leftPadding: 12; rightPadding: 12; onClicked: { root.activeName = modelData.name; deleteData.checked = false; confirmRemove.open() } }
                            }
                        }
                        ScrollBar.vertical: ScrollBar { policy: ScrollBar.AsNeeded }
                    }
                }
                Text { Layout.fillWidth: true; Layout.topMargin: 12; visible: root.notice.length > 0; text: root.notice; color: root.failed ? "#ffb4ab" : root.accent; font.pixelSize: 12; wrapMode: Text.Wrap }
            }
        }
        // A tela de abertura cobre a janela enquanto a biblioteca carrega.
        Rectangle {
            id: splash
            anchors.fill: parent
            z: 1000
            color: "#000000"
            visible: opacity > 0
            focus: visible
            Keys.onPressed: event => { event.accepted = true }
            MouseArea { anchors.fill: parent }

            Image {
                id: splashLogo
                anchors.centerIn: parent
                width: Math.min(220, parent.width * 0.3)
                height: width
                fillMode: Image.PreserveAspectFit
                source: "file://" + Quickshell.env("PAPA_MOSCA_LOGO")
                opacity: 0
                scale: 0.92
            }

            SequentialAnimation {
                running: true
                ParallelAnimation {
                    NumberAnimation { target: splashLogo; property: "opacity"; to: 1; duration: 420; easing.type: Easing.OutCubic }
                    NumberAnimation { target: splashLogo; property: "scale"; to: 1; duration: 520; easing.type: Easing.OutCubic }
                }
                PauseAnimation { duration: 1380 }
                NumberAnimation { target: splash; property: "opacity"; to: 0; duration: 480; easing.type: Easing.InOutCubic }
            }
        }
        Dialog {
            id: form
            anchors.centerIn: parent; width: Math.min(520, window.width - 48); modal: true; padding: 24
            closePolicy: Popup.CloseOnEscape
            background: Rectangle { radius: 20; color: root.panel; border.color: root.line }
            Overlay.modal: Rectangle { color: "#aa000000" }
            contentItem: ColumnLayout {
                spacing: 11
                Text { text: root.mode === "create" ? "Novo aplicativo" : "Editar aplicativo"; color: root.text; font.pixelSize: 22; font.bold: true }
                Text { text: "Personalize como seu site aparece na biblioteca."; color: root.muted; font.pixelSize: 12 }
                Item { Layout.preferredHeight: 4 }
                LabelText { text: "Nome" }
                Field { id: nameInput; Layout.fillWidth: true; placeholderText: "Ex.: YouTube" }
                LabelText { text: "Endereço do site" }
                Field { id: urlInput; Layout.fillWidth: true; placeholderText: "https://..." }
                LabelText { text: "Ícone opcional" }
                Field { id: iconInput; Layout.fillWidth: true; placeholderText: "Caminho ou nome de ícone do sistema" }
                RowLayout { Layout.fillWidth: true; spacing: 12
                    ColumnLayout { Layout.fillWidth: true; LabelText { text: "Largura" } Field { id: widthInput; Layout.fillWidth: true; validator: IntValidator { bottom: 200; top: 10000 } } }
                    ColumnLayout { Layout.fillWidth: true; LabelText { text: "Altura" } Field { id: heightInput; Layout.fillWidth: true; validator: IntValidator { bottom: 200; top: 10000 } } }
                }
                Text { Layout.fillWidth: true; visible: root.failed && root.notice.length > 0; text: root.notice; color: "#ffb4ab"; font.pixelSize: 12; wrapMode: Text.Wrap }
                Item { Layout.preferredHeight: 4 }
                RowLayout { Layout.alignment: Qt.AlignRight; spacing: 8
                    PillButton { text: "Cancelar"; onClicked: form.close() }
                    PillButton { text: runner.running ? "Salvando..." : "Salvar aplicativo"; primary: true; enabled: !runner.running
                        onClicked: {
                            const args = root.mode === "create"
                                ? ["--create", nameInput.text, urlInput.text, "--width", widthInput.text, "--height", heightInput.text]
                                : ["--edit", root.activeName, "--name", nameInput.text, "--url", urlInput.text, "--width", widthInput.text, "--height", heightInput.text]
                            if (iconInput.text.trim()) args.push("--icon", iconInput.text.trim())
                            root.action(args)
                        }
                    }
                }
            }
        }
        Dialog {
            id: confirmRemove
            anchors.centerIn: parent; width: Math.min(460, window.width - 48); modal: true; padding: 24
            background: Rectangle { radius: 20; color: root.panel; border.color: root.line }
            Overlay.modal: Rectangle { color: "#aa000000" }
            contentItem: ColumnLayout { spacing: 14
                Text { text: "Remover aplicativo?"; color: root.text; font.pixelSize: 21; font.bold: true }
                Text { Layout.fillWidth: true; text: "O atalho de " + root.activeName + " será removido. Seus dados são mantidos por padrão."; color: root.muted; font.pixelSize: 13; wrapMode: Text.Wrap }
                CheckBox { id: deleteData; text: "Apagar também os dados e logins do perfil"; palette.text: root.text; palette.windowText: root.text }
                Text { Layout.fillWidth: true; visible: root.failed && root.notice.length > 0; text: root.notice; color: "#ffb4ab"; font.pixelSize: 12; wrapMode: Text.Wrap }
                RowLayout { Layout.alignment: Qt.AlignRight
                    PillButton { text: "Cancelar"; onClicked: confirmRemove.close() }
                    PillButton { text: "Remover"; danger: true; enabled: !runner.running; onClicked: root.action(deleteData.checked ? ["--remove", root.activeName, "--delete-data"] : ["--remove", root.activeName]) }
                }
            }
        }
    }
}
