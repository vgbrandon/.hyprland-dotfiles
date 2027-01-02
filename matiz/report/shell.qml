import QtQuick
import Quickshell
import Quickshell.Io

// Informe gráfico de matiz: qs -p matiz/report
ShellRoot {
    FloatingWindow {
        title: "matiz: de la imagen al tema"
        implicitWidth: 1280
        implicitHeight: 960
        color: Report.background
        onVisibleChanged: {
            if (!visible)
                Qt.quit();
        }

        Flickable {
            id: page

            anchors.fill: parent
            contentHeight: content.height + 80
            boundsBehavior: Flickable.StopAtBounds
            focus: true

            function move(delta) {
                contentY = Math.max(0, Math.min(contentHeight - height, contentY + delta));
            }

            Keys.onUpPressed: move(-120)
            Keys.onDownPressed: move(120)
            Keys.onPressed: event => {
                if (event.key === Qt.Key_PageDown || event.key === Qt.Key_Space)
                    move(height * 0.85);
                else if (event.key === Qt.Key_PageUp)
                    move(-height * 0.85);
                else if (event.key === Qt.Key_Home)
                    contentY = 0;
                else if (event.key === Qt.Key_End)
                    move(contentHeight);
                else if (event.key === Qt.Key_O)
                    Report.choose();
                else if (event.key === Qt.Key_Escape)
                    Qt.quit();
            }

            Column {
                id: content

                readonly property var d: Report.data

                anchors.horizontalCenter: parent.horizontalCenter
                y: 40
                width: Math.min(1180, page.width - 80)

                Item {
                    width: parent.width
                    height: 70

                    Label {
                        text: "De la imagen al tema"
                        font.pixelSize: 26
                        font.bold: true
                        lineHeight: 1
                    }
                    Rectangle {
                        anchors.right: parent.right
                        width: 150
                        height: 34
                        radius: 8
                        color: hover.containsMouse ? Report.border : Report.surface

                        Label {
                            anchors.centerIn: parent
                            text: "Cargar imagen"
                            lineHeight: 1
                        }
                        MouseArea {
                            id: hover

                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: Report.choose()
                        }
                    }
                }

                Label {
                    width: parent.width
                    text: Report.error
                    visible: text !== ""
                    bottomPadding: 20
                }

                Loader {
                    width: parent.width
                    active: content.d !== null
                    sourceComponent: Steps {}
                }
            }
        }

        Rectangle {
            anchors.right: parent.right
            anchors.rightMargin: 6
            y: page.visibleArea.yPosition * page.height
            width: 5
            height: page.visibleArea.heightRatio * page.height
            radius: 3
            color: Qt.alpha(Report.text, 0.2)
        }

        DropArea {
            id: drop

            anchors.fill: parent
            keys: ["text/uri-list"]
            onDropped: event => {
                if (event.hasUrls)
                    Report.load(Report.localPath(event.urls[0]));
            }
        }
        Rectangle {
            anchors.fill: parent
            visible: drop.containsDrag
            color: Qt.alpha(Report.background, 0.85)

            Label {
                anchors.centerIn: parent
                text: "Suelta la imagen aquí"
                font.pixelSize: 20
            }
        }
    }

    IpcHandler {
        target: "report"

        function load(image: string): void {
            Report.load(image);
        }

        function choose(): void {
            Report.choose();
        }

        function scroll(y: int): void {
            page.contentY = 0;
            page.move(y);
        }
    }
}
