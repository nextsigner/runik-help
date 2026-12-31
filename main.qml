import QtQuick
import QtQuick.Controls
import QtCore
import "contenido.js" as C

// runik-help: cómo usar Runik. Modo básico, modo avanzado y novedades.
// Si en Runik está activado el modo para no videntes (Settings "apps", clave
// noVidente), se usa como Juegos: una opción por vez a pantalla completa, gestos
// con dos dedos y voz. Con TalkBack, el dedo llega por la capa de Runik.

Window {
    id: w
    visible: true
    width: Qt.platform.os === 'android' ? Screen.width : 720
    height: Qt.platform.os === 'android' ? Screen.height : 1000
    color: "black"
    title: "¿Cómo usar Runik?"

    property real fs: Math.max(16, Math.min(width, height) * 0.045 * cfg.zoom)
    readonly property color cAcento: "#ffe14d"
    readonly property color cVerde: "#3ccf7a"

    // Pantallas: "inicio", "lista" (secciones de un modo), "seccion", "novedades"
    property string pantalla: "inicio"
    property string modo: "basico"          // "basico" o "avanzado"
    property var seccion: null
    property int indice: 0                  // opción en pantalla (modo no vidente)
    property bool atrasUnaVez: false

    Settings {
        id: cfg
        category: "runik-help"
        property real zoom: 1.0
        property string ultimaNovedadVista: ""
    }
    property int novedadesSinVer: {
        let n = 0
        for (let i = 0; i < C.novedades.length; i++) {
            if (C.novedades[i].fecha + C.novedades[i].titulo === cfg.ultimaNovedadVista) break
            n++
        }
        return n
    }
    function marcarNovedadesVistas() {
        if (C.novedades.length > 0) cfg.ultimaNovedadVista = C.novedades[0].fecha + C.novedades[0].titulo
    }

    // ---------- La variable de Runik: apps.noVidente (igual que en Juegos) ----------
    readonly property int nInstancia: typeof instancias !== "undefined" && instancias.numero > 1 ? instancias.numero : 1
    property bool noVidente: false
    Settings { id: appsRunik; category: w.nInstancia > 1 ? "instancia" + w.nInstancia : "" }
    Settings { id: appsRunikPrimera }
    function aBool(v) { return v === true || v === "true" || v === 1 || v === "1" }
    function leerNoVidente() {
        let v
        try {
            appsRunik.sync()
            v = appsRunik.value("noVidente", undefined)
            if (v === undefined || v === null) v = appsRunikPrimera.value("noVidente", false)
        } catch (e) { v = false }
        noVidente = aBool(v)
    }
    function cambiarModoNoVidente() {
        noVidente = !noVidente
        try { appsRunik.setValue("noVidente", noVidente); appsRunik.sync() } catch (e) {}
        indice = 0
        pedirDedo()
        hablar(noVidente ? "Modo para personas no videntes activado. " + textoOpcion() : "Modo para personas no videntes desactivado")
    }

    // ---------- Voz ----------
    readonly property bool hayRunik: typeof accesibilidad !== "undefined"
    readonly property bool hayTalkback: hayRunik && accesibilidad.talkback === true
    readonly property bool runikPasaElDedo: hayRunik && typeof accesibilidad.exploracionPropia !== "undefined"
    property var voz: null
    function hablar(t) {
        if (!t) return
        if (hayTalkback) { try { accesibilidad.anunciar(t); return } catch (e) {} }
        if (hayRunik && typeof accesibilidad.decir === "function") { try { accesibilidad.decir(t); return } catch (e) {} }
        if (voz) { try { voz.stop(); voz.say(t) } catch (e) {} }
    }
    function callar() {
        try { if (hayRunik && typeof accesibilidad.callar === "function") accesibilidad.callar() } catch (e) {}
        if (voz) { try { voz.stop() } catch (e) {} }
    }
    function pedirDedo() {
        if (runikPasaElDedo) accesibilidad.exploracionPropia = noVidente
    }

    // ---------- Navegación ----------
    function secciones() { return modo === "avanzado" ? C.avanzado : C.basico }
    function nombreModo() { return modo === "avanzado" ? "Modo avanzado" : "Modo básico" }
    function ir(p) {
        callar()
        pantalla = p
        indice = 0
        flick.contentY = 0
        if (p === "novedades") marcarNovedadesVistas()
        if (noVidente) hablar(tituloPantalla() + ". " + textoOpcion())
    }
    function abrirModo(m) { modo = m; ir("lista") }
    function abrirSeccion(s) { seccion = s; ir("seccion") }
    function tituloPantalla() {
        if (pantalla === "lista") return nombreModo()
        if (pantalla === "seccion") return seccion ? seccion.titulo : ""
        if (pantalla === "novedades") return "Novedades"
        return "Cómo usar Runik"
    }
    function atras() {
        if (pantalla === "seccion") { ir("lista"); return }
        if (pantalla === "lista" || pantalla === "novedades") { ir("inicio"); return }
        // Con Escape en Runik Linux, Runik pregunta si cerrar
        if (typeof atajos !== "undefined" && atajos.porEscape()) { Qt.quit(); return }
        if (atrasUnaVez) { volverARunik(); return }
        atrasUnaVez = true
        tAtras.restart()
        hablar("Para volver a Runik, hacé Atrás otra vez")
    }
    Timer { id: tAtras; interval: 2500; onTriggered: w.atrasUnaVez = false }
    function volverARunik() {
        callar()
        if (typeof unik !== "undefined" && typeof unik.reiniciar === "function") {
            hablar("Volviendo a Runik")
            unik.reiniciar("")
        } else {
            Qt.quit()
        }
    }

    // ---------- Opciones de la pantalla actual (las usa el modo no vidente) ----------
    function opciones() {
        let L = []
        if (pantalla === "inicio") {
            L.push({ texto: "Modo básico", voz: "Modo básico: cómo usar Runik. Tocá dos veces para entrar", ir: () => abrirModo("basico") })
            L.push({ texto: "Modo avanzado", voz: "Modo avanzado: funciones de C++, WhatsApp, 3D, SQLite y más, para programadores. Tocá dos veces para entrar", ir: () => abrirModo("avanzado") })
            L.push({ texto: "Novedades" + (novedadesSinVer > 0 ? " (" + novedadesSinVer + " nuevas)" : ""),
                     voz: "Novedades: los últimos cambios de Runik" + (novedadesSinVer > 0 ? ". Hay " + novedadesSinVer + " sin ver" : "") + ". Tocá dos veces para entrar",
                     ir: () => ir("novedades") })
            L.push({ texto: "Cómo se usa esta ayuda", voz: "Cómo se usa esta ayuda. Tocá dos veces para escucharlo", ir: () => hablar(textoAyuda()) })
            L.push({ texto: "Modo para no videntes: Sí", voz: "Modo para personas no videntes: activado. Tocá dos veces para desactivarlo", ir: () => cambiarModoNoVidente() })
            L.push({ texto: "Volver a Runik", voz: "Volver a Runik. Tocá dos veces para salir de la ayuda", ir: () => volverARunik() })
        } else if (pantalla === "lista") {
            let S = secciones()
            for (let i = 0; i < S.length; i++) {
                let s = S[i]
                L.push({ texto: s.titulo, voz: s.titulo + ". Tocá dos veces para leer", ir: () => abrirSeccion(s) })
            }
            L.push({ texto: "Volver", voz: "Volver al inicio de la ayuda", ir: () => ir("inicio") })
        } else if (pantalla === "seccion" && seccion) {
            for (let i = 0; i < seccion.p.length; i++) {
                let t = seccion.p[i]
                L.push({ texto: t, voz: t, ir: () => hablar(t) })
            }
            if (seccion.codigo)
                L.push({ texto: "Ejemplo de código", voz: "Hay un ejemplo de código. Tocá dos veces para escucharlo", ir: () => hablar(seccion.codigo) })
            L.push({ texto: "Volver", voz: "Volver a la lista de " + nombreModo(), ir: () => ir("lista") })
        } else if (pantalla === "novedades") {
            for (let i = 0; i < C.novedades.length; i++) {
                let n = C.novedades[i]
                L.push({ texto: n.titulo, voz: n.titulo + ". " + fechaHablada(n.fecha) + ". " + n.texto, ir: () => hablar(n.texto) })
            }
            L.push({ texto: "Volver", voz: "Volver al inicio de la ayuda", ir: () => ir("inicio") })
        }
        return L
    }
    readonly property var lista: opciones()
    function fechaHablada(f) {
        let m = ["enero", "febrero", "marzo", "abril", "mayo", "junio", "julio", "agosto", "septiembre", "octubre", "noviembre", "diciembre"]
        let p = f.split("-")
        return p.length === 3 ? parseInt(p[2]) + " de " + m[parseInt(p[1]) - 1] + " de " + p[0] : f
    }
    function textoOpcion() { let o = lista[Math.max(0, Math.min(indice, lista.length - 1))]; return o ? o.voz : "" }
    function textoAyuda() {
        return "Ayuda de Runik. En la pantalla hay una sola cosa por vez. Deslizá con dos dedos a la izquierda o a la derecha "
             + "para pasar a la siguiente o a la anterior, y tocá dos veces para elegir. Un toque repite. "
             + "Deslizar con dos dedos hacia arriba dice esta ayuda. Dentro de un tema, cada párrafo es una parada. "
             + "Con el gesto Atrás volvés a la pantalla anterior."
    }
    function mover(n) {
        let i = indice + n, vuelta = ""
        if (i >= lista.length) { i = 0; vuelta = "Volviste al principio. " }
        if (i < 0) { i = lista.length - 1; vuelta = "Último. " }
        indice = i
        hablar(vuelta + textoOpcion())
    }
    function activar() { let o = lista[indice]; if (o) o.ir() }

    // ---------- Teclado (Atrás, y flechas en modo no vidente) ----------
    Item {
        id: teclas
        anchors.fill: parent
        focus: true
        Keys.onPressed: (e) => {
            if (e.key === Qt.Key_Back || e.key === Qt.Key_Escape) { e.accepted = true; return }
            if (!w.noVidente) return
            if (e.key === Qt.Key_Right || e.key === Qt.Key_Down) { w.mover(1); e.accepted = true }
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Up) { w.mover(-1); e.accepted = true }
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter) { w.activar(); e.accepted = true }
            else if (e.key === Qt.Key_Space) { w.hablar(w.textoOpcion()); e.accepted = true }
        }
        Keys.onReleased: (e) => { if (e.key === Qt.Key_Back || e.key === Qt.Key_Escape) { e.accepted = true; w.atras() } }
    }
    onClosing: (close) => { if (pantalla !== "inicio") { close.accepted = false; atras() } }

    // ---------- Componentes ----------
    component Boton: Rectangle {
        id: b
        property string texto: ""
        property color borde: "white"
        signal click()
        width: parent ? parent.width : 100
        height: tb.implicitHeight + w.fs * 1.2
        radius: w.fs * 0.3
        color: mb.pressed ? "#202020" : "black"
        border.color: borde
        border.width: 2
        Text {
            id: tb
            anchors.centerIn: parent
            width: parent.width - w.fs
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: b.texto
            color: "white"
            font.pixelSize: w.fs
            font.bold: true
            Accessible.ignored: true
        }
        MouseArea { id: mb; anchors.fill: parent; onClicked: b.click() }
        Accessible.role: Accessible.Button
        Accessible.name: texto
        Accessible.onPressAction: b.click()
    }
    component Parrafo: Text {
        width: parent ? parent.width : 100
        wrapMode: Text.WordWrap
        color: "white"
        font.pixelSize: w.fs
        font.bold: true
        textFormat: Text.PlainText
    }

    // ================== PARA VIDENTES ==================
    Item {
        visible: !w.noVidente
        anchors.fill: parent
        Rectangle {
            id: cab
            width: parent.width
            height: w.fs * 3
            color: "black"
            Rectangle { anchors.bottom: parent.bottom; width: parent.width; height: 2; color: "white" }
            Boton {
                id: bAtras
                visible: w.pantalla !== "inicio"
                texto: "‹ Volver"
                width: w.fs * 5.5
                height: w.fs * 2.2
                x: w.fs * 0.3
                anchors.verticalCenter: parent.verticalCenter
                onClick: w.atras()
            }
            Text {
                anchors.left: bAtras.visible ? bAtras.right : parent.left
                anchors.right: parent.right
                anchors.margins: w.fs * 0.5
                anchors.verticalCenter: parent.verticalCenter
                horizontalAlignment: bAtras.visible ? Text.AlignLeft : Text.AlignHCenter
                elide: Text.ElideRight
                text: w.tituloPantalla()
                color: w.cAcento
                font.pixelSize: w.fs * 1.15
                font.bold: true
                Accessible.role: Accessible.Heading
                Accessible.name: text
            }
        }
        Flickable {
            id: flick
            anchors.top: cab.bottom
            anchors.bottom: parent.bottom
            width: parent.width
            contentHeight: col.height + w.fs * 2
            clip: true
            boundsBehavior: Flickable.StopAtBounds
            Column {
                id: col
                x: w.fs * 0.6
                y: w.fs * 0.6
                width: flick.width - w.fs * 1.2
                spacing: w.fs * 0.6

                // ----- Inicio -----
                Column {
                    visible: w.pantalla === "inicio"
                    width: parent.width
                    spacing: w.fs * 0.6
                    Parrafo { text: "Elegí cómo querés aprender a usar Runik."; color: "#d0d0d0" }
                    Boton { texto: "MODO BÁSICO\nCómo usar Runik"; borde: w.cVerde; onClick: w.abrirModo("basico") }
                    Boton { texto: "MODO AVANZADO\nC++, WhatsApp, 3D, SQLite y más"; borde: w.cAcento; onClick: w.abrirModo("avanzado") }
                    Boton {
                        texto: "NOVEDADES" + (w.novedadesSinVer > 0 ? "\n" + w.novedadesSinVer + " sin ver" : "\nÚltimos cambios de Runik")
                        borde: w.novedadesSinVer > 0 ? "#ff6b6b" : "white"
                        onClick: w.ir("novedades")
                    }
                    Row {
                        width: parent.width
                        spacing: w.fs * 0.5
                        Boton { width: (parent.width - w.fs * 0.5) / 2; texto: "Letra −"; onClick: cfg.zoom = Math.max(0.6, cfg.zoom - 0.1) }
                        Boton { width: (parent.width - w.fs * 0.5) / 2; texto: "Letra +"; onClick: cfg.zoom = Math.min(2.2, cfg.zoom + 0.1) }
                    }
                    Boton { texto: "Modo para no videntes: No (tocá para activarlo)"; borde: "#808080"; onClick: w.cambiarModoNoVidente() }
                    Boton { texto: "Volver a Runik"; borde: "#ff6b6b"; onClick: w.volverARunik() }
                }

                // ----- Lista de secciones -----
                Repeater {
                    model: w.pantalla === "lista" ? w.secciones() : []
                    Boton { texto: modelData.titulo; onClick: w.abrirSeccion(modelData) }
                }

                // ----- Una sección -----
                Repeater {
                    model: w.pantalla === "seccion" && w.seccion ? w.seccion.p : []
                    Parrafo { text: modelData }
                }
                Rectangle {
                    visible: w.pantalla === "seccion" && w.seccion !== null && w.seccion.codigo !== undefined
                    width: parent.width
                    height: tCodigo.implicitHeight + w.fs
                    color: "#111111"
                    border.color: w.cAcento
                    border.width: 2
                    radius: w.fs * 0.3
                    clip: true
                    Text {
                        id: tCodigo
                        x: w.fs * 0.5
                        y: w.fs * 0.5
                        width: parent.width - w.fs
                        wrapMode: Text.WrapAnywhere
                        text: w.seccion && w.seccion.codigo ? w.seccion.codigo : ""
                        color: w.cAcento
                        font.family: "monospace"
                        font.pixelSize: w.fs * 0.75
                        font.bold: true
                        textFormat: Text.PlainText
                    }
                }
                Row {
                    visible: w.pantalla === "seccion"
                    width: parent.width
                    spacing: w.fs * 0.5
                    Boton {
                        width: (parent.width - w.fs * 0.5) / 2
                        texto: "🔊 Escuchar"
                        onClick: if (w.seccion) w.hablar(w.seccion.titulo + ". " + w.seccion.p.join(" "))
                    }
                    Boton { width: (parent.width - w.fs * 0.5) / 2; texto: "■ Callar"; onClick: w.callar() }
                }

                // ----- Novedades -----
                Repeater {
                    model: w.pantalla === "novedades" ? C.novedades : []
                    Rectangle {
                        width: col.width
                        height: cn.height + w.fs
                        color: "black"
                        border.color: index < w.novedadesSinVer ? "#ff6b6b" : "#777777"
                        border.width: 2
                        radius: w.fs * 0.3
                        Column {
                            id: cn
                            x: w.fs * 0.5
                            y: w.fs * 0.5
                            width: parent.width - w.fs
                            spacing: w.fs * 0.2
                            Parrafo { text: modelData.titulo; color: w.cAcento }
                            Parrafo { text: modelData.fecha; color: "#c0c0c0"; font.pixelSize: w.fs * 0.8 }
                            Parrafo { text: modelData.texto }
                        }
                    }
                }
            }
        }
    }

    // ================== PARA NO VIDENTES (una opción a pantalla completa) ==================
    Item {
        visible: w.noVidente
        anchors.fill: parent
        Rectangle {
            id: cabNV
            width: parent.width
            height: w.fs * 2.2
            color: "#141414"
            Text { x: w.fs * 0.4; anchors.verticalCenter: parent.verticalCenter; width: parent.width * 0.7; elide: Text.ElideRight
                   text: w.tituloPantalla().toUpperCase(); color: "white"; font.pixelSize: w.fs; font.bold: true }
            Text { anchors.right: parent.right; anchors.rightMargin: w.fs * 0.4; anchors.verticalCenter: parent.verticalCenter
                   text: (w.indice + 1) + "/" + w.lista.length; color: w.cAcento; font.pixelSize: w.fs; font.bold: true }
        }
        Rectangle {
            anchors.top: cabNV.bottom
            anchors.bottom: parent.bottom
            anchors.left: parent.left
            anchors.right: parent.right
            anchors.margins: w.fs * 0.4
            radius: w.fs * 0.5
            color: "black"
            border.color: "white"
            border.width: Math.max(4, w.fs * 0.25)
            Text {
                anchors.fill: parent
                anchors.margins: w.fs
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                wrapMode: Text.WordWrap
                fontSizeMode: Text.Fit
                minimumPixelSize: w.fs * 0.8
                font.pixelSize: w.fs * 3
                font.bold: true
                color: "white"
                text: w.lista[w.indice] ? w.lista[w.indice].texto : ""
            }
            Accessible.role: Accessible.Button
            Accessible.name: w.textoOpcion()
            Accessible.onPressAction: w.activar()
        }
        // Gestos: dos dedos a los costados, doble toque, un toque repite
        MouseArea {
            anchors.fill: parent
            property real x0: 0
            property real y0: 0
            onPressed: (m) => { x0 = m.x; y0 = m.y }
            onReleased: (m) => {
                let dx = m.x - x0, dy = m.y - y0
                if (Math.max(Math.abs(dx), Math.abs(dy)) < Math.min(w.width, w.height) * 0.12) return
                if (w.hayTalkback) { if (Math.abs(dx) >= Math.abs(dy)) w.mover(dx < 0 ? 1 : -1); else w.hablar(w.textoAyuda()) }
                else w.hablar("Deslizá con dos dedos")
            }
            onClicked: (m) => {
                if (Math.abs(m.x - x0) + Math.abs(m.y - y0) > w.fs) return
                if (w.hayTalkback) w.activar(); else w.hablar(w.textoOpcion())
            }
            onDoubleClicked: if (!w.hayTalkback) w.activar()
        }
        DragHandler {
            target: null
            minimumPointCount: 2
            maximumPointCount: 2
            enabled: !w.hayTalkback
            property real ultDx: 0
            property real ultDy: 0
            onActiveTranslationChanged: { ultDx = activeTranslation.x; ultDy = activeTranslation.y }
            onActiveChanged: {
                if (active) { ultDx = 0; ultDy = 0; return }
                if (Math.max(Math.abs(ultDx), Math.abs(ultDy)) < Math.min(w.width, w.height) * 0.07) return
                if (Math.abs(ultDx) >= Math.abs(ultDy)) w.mover(ultDx < 0 ? 1 : -1)
                else if (ultDy < 0) w.hablar(w.textoAyuda())
                else w.hablar(w.textoOpcion())
            }
        }
    }
    // Con TalkBack, el dedo llega por la capa de Runik
    Connections {
        target: w.runikPasaElDedo && w.noVidente ? accesibilidad : null
        ignoreUnknownSignals: true
        function onExplorado(x, y, fase) { if (fase === 0) w.hablar(w.textoOpcion()) }
        function onDobleToque() { w.activar() }
        function onAjustado(direccion) { w.mover(direccion > 0 ? -1 : 1) }
    }

    Component.onCompleted: {
        try {
            voz = Qt.createQmlObject("import QtQuick; import QtTextToSpeech; TextToSpeech { }", w, "voz")
            try { voz.locale = Qt.locale("es_AR") } catch (e) {}
        } catch (e) { voz = null }
        leerNoVidente()
        pedirDedo()
        teclas.forceActiveFocus()
        if (noVidente)
            Qt.callLater(() => w.hablar("Ayuda de Runik. Deslizá con dos dedos a los costados para recorrer y tocá dos veces para elegir. "
                                        + (w.novedadesSinVer > 0 ? "Hay " + w.novedadesSinVer + " novedades sin ver. " : "") + w.textoOpcion()))
    }
    Component.onDestruction: if (runikPasaElDedo) accesibilidad.exploracionPropia = false
}
