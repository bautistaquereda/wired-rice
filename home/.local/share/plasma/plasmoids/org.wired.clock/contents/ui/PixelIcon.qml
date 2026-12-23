import QtQuick
// Dibuja una grilla: '#' = color "on", '+' = color "off", otro = vacío.
// thin: true => cada celda es un nodo y se une con sus vecinas con líneas de 1 px
// (misma forma y tamaño que en modo bloque, pero con trazo fino). px = escala de la grilla.
Item {
    id: pi
    property var rows: []
    property color on: "#f5a9c8"
    property color off: "#3a3340"
    property int px: 2
    property bool thin: true
    readonly property int cols: rows.length ? rows[0].length : 0
    implicitWidth: thin ? Math.max(1, (cols - 1) * px + 1) : cols * px
    implicitHeight: thin ? Math.max(1, (rows.length - 1) * px + 1) : rows.length * px
    function at(x, y) { const r = pi.rows[y]; return r && x >= 0 && x < r.length ? r[x] : "." }
    Canvas {
        id: cv
        anchors.fill: parent
        onPaint: {
            const c = getContext("2d");
            c.reset();
            const k = pi.px;
            for (let y = 0; y < pi.rows.length; y++) {
                const r = pi.rows[y];
                for (let x = 0; x < r.length; x++) {
                    const ch = r[x];
                    if (ch !== "#" && ch !== "+") continue;
                    c.fillStyle = "" + (ch === "#" ? pi.on : pi.off);
                    if (!pi.thin) { c.fillRect(x * k, y * k, k, k); continue; }
                    const X = x * k, Y = y * k;
                    const R = pi.at(x + 1, y) === ch, D = pi.at(x, y + 1) === ch, L = pi.at(x - 1, y) === ch;
                    c.fillRect(X, Y, 1, 1);
                    if (R) c.fillRect(X, Y, k, 1);
                    if (D) c.fillRect(X, Y, 1, k);
                    if (pi.at(x + 1, y + 1) === ch && !R && !D) for (let i = 0; i <= k; i++) c.fillRect(X + i, Y + i, 1, 1);
                    if (pi.at(x - 1, y + 1) === ch && !L && !D) for (let i = 0; i <= k; i++) c.fillRect(X - i, Y + i, 1, 1);
                }
            }
        }
    }
    onRowsChanged: cv.requestPaint()
    onOnChanged: cv.requestPaint()
    onOffChanged: cv.requestPaint()
    onPxChanged: cv.requestPaint()
    onThinChanged: cv.requestPaint()
}
