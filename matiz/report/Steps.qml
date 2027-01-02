import QtQuick

Column {
    id: root

    readonly property var d: Report.data
    readonly property var gray: d.used === null

    Section {
        step: 1
        title: "La imagen"
        body: `${Report.image.split("/").pop()}\n\nSe reduce a 256 px y cada píxel pasa a OKLCH, que separa claridad, croma (viveza) y tono como los percibe el ojo.\n\nCroma medio: ${Report.number(root.d.colorfulness, 3)}. ${root.d.color >= 1 ? "Hay color de sobra para teñir el tema." : root.d.color > 0.1 ? `Es algo escaso: el tema se tiñe al ${Math.round(root.d.color * 100)} %.` : "Casi no tiene color: el tema queda neutro."}`

        Image {
            width: parent.width
            height: width * 0.5
            source: Report.picture
            sourceSize.width: 1600
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
    }

    Section {
        step: 2
        title: "Qué tonos tiene"
        body: "Se cuentan dos cosas. Por superficie gana lo que más ocupa: da el tono del fondo. Por viveza gana lo que más llama: da los acentos.\n\nLo casi negro, blanco o gris apenas cuenta. Pasa el ratón para ver cada tono."

        Column {
            width: parent.width
            spacing: 24

            HueChart {
                width: parent.width
                title: "Por superficie"
                bins: root.d.surface
                marks: root.d.base.c > 0 ? [{ "h": root.d.base.h, "label": "fondo" }] : []
            }
            HueChart {
                width: parent.width
                title: "Por viveza"
                bins: root.d.vivid
                marks: root.d.accents.filter(a => a.origin !== null).map(a => ({ "h": a.origin, "label": Report.names[a.role] }))
            }
        }
    }

    Section {
        step: 3
        title: "Qué armonía encaja"
        theory: "Plantillas de Matsuda"
        body: root.gray ? "Sin tonos no hay armonía que buscar: se queda sin plantilla." : `Cada plantilla es una forma que se gira sobre la rueda hasta cubrir los tonos de la imagen. Gana la de menor coste: cuánto color deja fuera más lo ancha que es.\n\nAquí gana la ${root.d.templates.find(t => t.chosen).name}.${root.d.used.name !== root.d.templates.find(t => t.chosen).name ? ` No caben tres acentos distintos, así que se ensancha a ${root.d.used.name}.` : ""}\n\nLos círculos huecos son los tonos de la imagen; los rellenos, los acentos finales.`

        Row {
            width: parent.width
            spacing: 40

            Wheel {
                width: 300
                height: 300
                thickness: 26
                harmony: root.d.used
                dots: root.gray ? [] : root.d.hues.map(hue => ({ "h": hue.h, "filled": false })).concat(root.d.accents.map(a => ({ "h": a.h, "filled": true, "color": a.color })))
            }

            Grid {
                columns: 4
                columnSpacing: 24
                rowSpacing: 20

                Repeater {
                    model: root.d.templates

                    Column {
                        id: option

                        required property var modelData

                        spacing: 6

                        Wheel {
                            width: 96
                            height: 96
                            thickness: 9
                            harmony: option.modelData
                            opacity: option.modelData.chosen ? 1 : 0.55
                        }
                        Label {
                            width: 96
                            horizontalAlignment: Text.AlignHCenter
                            text: option.modelData.name
                            font.bold: option.modelData.chosen
                            lineHeight: 1
                        }
                        Label {
                            width: 96
                            horizontalAlignment: Text.AlignHCenter
                            text: (option.modelData.chosen ? "gana · " : "coste ") + Report.number(option.modelData.cost, 1)
                            color: option.modelData.chosen ? Report.text : Report.dim
                            font.pixelSize: 11
                            lineHeight: 1
                        }
                    }
                }
            }
        }
    }

    Section {
        step: 4
        title: "Los tres acentos"
        theory: "Contraste de tono (Itten)"
        body: "El principal es el tono que más destaca. Los otros dos se buscan en la imagen y se giran 30° como mucho para entrar en la armonía.\n\nSi faltan tonos, los da la plantilla: son los más alejados de los ya elegidos."

        Row {
            width: parent.width
            spacing: 24

            Repeater {
                model: root.d.accents

                Column {
                    id: pick

                    required property var modelData
                    readonly property real turn: modelData.origin === null ? 0 : (modelData.h - modelData.origin + 540) % 360 - 180

                    width: (parent.width - 48) / 3
                    spacing: 10

                    Row {
                        width: parent.width
                        height: 72
                        spacing: 2

                        Rectangle {
                            width: pick.modelData.origin === null ? 0 : parent.width * 0.3
                            height: parent.height
                            visible: width > 0
                            topLeftRadius: 8
                            bottomLeftRadius: 8
                            color: pick.modelData.origin_color ?? "transparent"
                        }
                        Rectangle {
                            width: parent.width - (pick.modelData.origin === null ? 0 : parent.width * 0.3 + 2)
                            height: parent.height
                            topLeftRadius: pick.modelData.origin === null ? 8 : 0
                            bottomLeftRadius: topLeftRadius
                            topRightRadius: 8
                            bottomRightRadius: 8
                            color: pick.modelData.color
                        }
                    }
                    Label {
                        text: `${Report.names[pick.modelData.role]}  ${pick.modelData.color}`
                        lineHeight: 1
                    }
                    Label {
                        width: parent.width
                        color: Report.dim
                        text: root.gray ? "Sin tono: se distingue por claridad." : pick.modelData.origin === null ? `No está en la imagen: lo da la plantilla, a ${Math.round(pick.modelData.h)}°.` : Math.abs(pick.turn) < 0.5 ? `De la imagen, a ${Math.round(pick.modelData.h)}°, sin mover.` : `De la imagen, girado ${Math.round(Math.abs(pick.turn))}° (de ${Math.round(pick.modelData.origin)}° a ${Math.round(pick.modelData.h)}°).`
                    }
                }
            }
        }
    }

    Section {
        step: 5
        title: "Cuánto de cada cosa"
        theory: "Contraste de cantidad (Itten) y OKLCH"
        body: "Lo que ocupa mucho va oscuro y casi sin color; lo que ocupa poco, claro y vivo.\n\nLas superficies comparten tono y solo cambian de claridad, así que parecen capas de un mismo material."

        Column {
            width: parent.width
            spacing: 30

            ToneChart {
                width: parent.width
            }
            Row {
                spacing: 16

                Repeater {
                    model: ["sunken", "background", "surface", "surface_high", "border"]

                    Swatch {
                        required property string modelData

                        size: 100
                        tone: Report.scheme[modelData]
                        name: Report.names[modelData]
                    }
                }
            }
        }
    }

    Section {
        step: 6
        title: "Colores con significado"
        body: "Un error debe verse rojo con cualquier fondo. Si la imagen tiene ese color, se usa el suyo. Si no, se parte del ideal y se mezcla un 20 % del tono dominante, como si lo bañara su luz."

        Column {
            width: parent.width
            spacing: 30

            Row {
                spacing: 16

                Repeater {
                    model: root.d.semantic

                    Column {
                        id: meaning

                        required property var modelData

                        width: 96
                        spacing: 8

                        Rectangle {
                            width: parent.width
                            height: 20
                            radius: 6
                            color: meaning.modelData.own ?? meaning.modelData.ideal
                        }
                        Label {
                            width: parent.width
                            horizontalAlignment: Text.AlignHCenter
                            text: "↓"
                            color: Report.dim
                            lineHeight: 1
                        }
                        Swatch {
                            size: 96
                            tone: meaning.modelData.color
                            name: Report.names[meaning.modelData.name]
                            note: meaning.modelData.own ? "de la imagen" : "creado"
                        }
                    }
                }
            }

            Row {
                spacing: 16
                visible: root.d.error.before !== root.d.error.after

                Swatch {
                    size: 120
                    tone: Report.scheme.accent
                    name: "acento"
                }
                Swatch {
                    size: 120
                    tone: root.d.error.before
                    name: "error, antes"
                    note: `distancia ${Report.number(root.d.error.distance_before, 2)}`
                }
                Swatch {
                    size: 120
                    tone: root.d.error.after
                    name: "error, ahora"
                    note: `distancia ${Report.number(root.d.error.distance, 2)}`
                }
                Label {
                    width: 320
                    color: Report.dim
                    text: "El rojo se parecía demasiado al acento, así que se movió a otro rojo. Por debajo de 0,05 dos colores casi no se distinguen en texto."
                }
            }
            Label {
                width: parent.width
                visible: root.d.error.before === root.d.error.after
                color: Report.dim
                text: `El error y el acento ya se distinguen (distancia ${Report.number(root.d.error.distance, 2)}): no hace falta mover el rojo.`
            }
        }
    }

    Section {
        step: 7
        title: "Que se lea sin cansar"
        theory: "Contraste APCA"
        body: "Cada texto se aclara hasta su contraste. El normal se queda en 79 porque más brillo cansa en sesiones largas; los comentarios se leen sin competir con el código."

        ContrastChart {
            width: parent.width
        }
    }

    Section {
        step: 8
        title: "El código"
        body: "Cinco colores: los tres acentos y los dos con significado más cercanos al tema. Si un acento se confunde con otro color o con el texto, se cambia.\n\nLas palabras clave van neutras: son muchas y se reconocen sin color."

        Column {
            width: parent.width
            spacing: 28

            Row {
                spacing: 16

                Repeater {
                    model: ["definiciones", "llamadas", "textos", "tipos", "números"]

                    Swatch {
                        required property int index
                        required property string modelData

                        size: 130
                        tone: Report.scheme.code[index]
                        name: modelData
                        note: "es el " + Report.names[root.d.code_from[index]]
                    }
                }
            }
            Code {}
        }
    }

    Section {
        step: 9
        title: "Todo junto"
        body: "Maqueta del escritorio con esta paleta: barra, editor, terminal con sus 16 colores y un aviso de error.\n\nCarga otra imagen para comparar. Esto no toca tu tema actual."

        Desktop {
            width: parent.width
        }
    }
}
