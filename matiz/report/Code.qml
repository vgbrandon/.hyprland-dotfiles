import QtQuick

// Fragmento coloreado con los mismos papeles que la plantilla de Zed.
Label {
    readonly property var c: Report.scheme.code ?? ["", "", "", "", ""]

    function paint(color, words) {
        return `<font color="${color}">${words}</font>`;
    }

    textFormat: Text.RichText
    wrapMode: Text.NoWrap
    lineHeight: 1.45
    text: {
        const s = Report.scheme;
        if (!s.code)
            return "";
        const dim = words => paint(s.text_dim, words);
        const gap = "&nbsp;&nbsp;&nbsp;&nbsp;";
        return [
            `<i>${paint(s.comment, "// Busca el tono que más se repite")}</i>`,
            `${dim("fn")} ${paint(c[0], "dominante")}${dim("(")}ruta${dim(":")} ${paint(c[3], "Path")}${dim(") -&gt;")} ${paint(c[3], "Color")} ${dim("{")}`,
            `${gap}${dim("let")} pixeles ${dim("=")} ${paint(c[1], "leer")}${dim("(")}ruta${dim(",")} ${paint(c[4], "256")}${dim(");")}`,
            `${gap}${dim("if")} pixeles${dim(".")}${paint(c[1], "is_empty")}${dim("() {")}`,
            `${gap}${gap}${dim("return")} ${paint(c[3], "Color")}${dim("::")}${paint(c[1], "from")}${dim("(")}${paint(c[2], '"#7aa2f7"')}${dim(");")}`,
            `${gap}${dim("}")}`,
            `${gap}${paint(c[1], "histograma")}${dim("(")}pixeles${dim(").")}${paint(c[1], "maximo")}${dim("()")}`,
            dim("}")
        ].join("<br>");
    }
}
