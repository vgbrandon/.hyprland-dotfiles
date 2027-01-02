import QtQuick
import qs.services

// Solo entre secciones (cabecera, cuerpo, pie), nunca entre filas de un mismo grupo.
Rectangle {
    width: parent ? parent.width : 0
    height: 1
    color: Theme.fg(0.07)
}
