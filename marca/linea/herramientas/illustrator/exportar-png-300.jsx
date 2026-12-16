//@target illustrator
// ===========================================================================
// exportar-png-300.jsx - FXCKING STAR, graficos de la linea Reliq
//
// QUE HACE
//   Exporta CADA mesa de trabajo (artboard) del documento abierto como PNG
//   a 300 ppi con fondo transparente y bordes duros (sin semitransparencia),
//   que es lo que piden DTF y DTG. Los PNG quedan en la misma carpeta que el
//   archivo:
//     una sola mesa de trabajo:  <archivo>-300dpi.png
//     varias:                    <archivo>-<mesa de trabajo>-300dpi.png
//   Si ya existe un PNG con ese nombre NO lo borra: guarda uno nuevo con -2,
//   -3... al final. Lo oculto (capas apagadas) no sale en el PNG; asi se
//   saca, por ejemplo, la version de una sola tinta apagando "contorno".
//   No cambia el dibujo.
//
// COMO SE USA
//   Guarda el archivo primero (necesita saber en que carpeta esta).
//   Archivo > Secuencias de comandos > Otra secuencia de comandos...
//   (File > Scripts > Other Script...) y elige este archivo.
//
// POR QUE ASI (Adobe Illustrator 2024 Scripting Reference: JavaScript)
//   - Se usa exportFile con ExportOptionsPNG24, que esta documentado completo:
//     transparencia, suavizado (antiAliasing), recorte a la mesa de trabajo y
//     escala horizontal/vertical donde 100 = 100 %.
//   - Illustrator mide en puntos: 1 pt = 1/72 de pulgada. Para 300 pixeles
//     por pulgada la escala es 300 / 72 * 100 = 416.67 %.
//   - antiAliasing = false: bordes duros, sin pixeles a medio transparentar.
//   - exportForScreens casi no esta documentado y imageCapture no dice en que
//     formato escribe; por eso no se usan.
//   - Sin confirmar en la documentacion: que el recorte use la mesa de trabajo
//     ACTIVA (asi lo hacen todos los scripts conocidos) y si el PNG dice
//     300 o 72 ppi en sus datos. Lo que importa al taller son los pixeles:
//     el aviso final dice cuantos debe tener cada PNG; compruebalo.
//   - Archivo en ASCII a proposito; los acentos van con escapes \u.
// ===========================================================================

var resultado = (function () {
    var PPI = 300;
    var ESCALA = PPI / 72 * 100;            // 416.67 %

    // Deja solo letras, numeros, - y _ (sin espacios ni acentos).
    function limpiar(texto) {
        var t = String(texto).replace(/[^A-Za-z0-9_\-]+/g, "-");
        t = t.replace(/^-+/, "").replace(/-+$/, "");
        return t === "" ? "mesa" : t;
    }

    // Devuelve un nombre (sin extension) que todavia no exista como PNG.
    function nombreLibre(carpeta, nombre) {
        var prueba = nombre;
        var n = 2;
        while (new File(carpeta + "/" + prueba + ".png").exists) {
            prueba = nombre + "-" + n;
            n++;
        }
        return prueba;
    }

    function cm(puntos) {
        return Math.round(Math.abs(puntos) / 72 * 2.54 * 10) / 10;
    }

    function px(puntos) {
        return Math.round(Math.abs(puntos) / 72 * PPI);
    }

    // ----- Programa -----
    if (app.documents.length === 0) {
        alert("No hay ning\u00fan archivo abierto.");
        return "sin documento";
    }

    var doc = app.activeDocument;
    // fullName es el archivo en disco; si nunca se guardo, no existe.
    var carpeta = "";
    try {
        if (doc.fullName.exists) {
            carpeta = doc.fullName.parent.fsName;
        }
    } catch (e) {
        carpeta = "";
    }
    if (carpeta === "") {
        alert("Guarda el archivo primero (Archivo > Guardar como...).\n" +
            "Los PNG se guardan en la misma carpeta que el archivo.");
        return "documento sin guardar";
    }

    var base = limpiar(doc.name.replace(/\.[^\.]+$/, ""));
    var opciones = new ExportOptionsPNG24();
    opciones.transparency = true;           // fondo transparente
    opciones.antiAliasing = false;          // bordes duros
    opciones.artBoardClipping = true;       // solo lo que cabe en la mesa de trabajo
    opciones.matte = false;                 // sin color de fondo
    opciones.saveAsHTML = false;
    opciones.horizontalScale = ESCALA;
    opciones.verticalScale = ESCALA;

    var mesas = doc.artboards;
    var activa = mesas.getActiveArtboardIndex();
    var nivel = app.userInteractionLevel;
    var hechos = [];
    var i, nombre, r;

    try {
        app.userInteractionLevel = UserInteractionLevel.DONTDISPLAYALERTS;
        for (i = 0; i < mesas.length; i++) {
            mesas.setActiveArtboardIndex(i);
            nombre = (mesas.length === 1) ? base + "-300dpi" : base + "-" + limpiar(mesas[i].name) + "-300dpi";
            nombre = nombreLibre(carpeta, nombre);
            // Sin extension: Illustrator agrega ".png" solo.
            doc.exportFile(new File(carpeta + "/" + nombre), ExportType.PNG24, opciones);
            r = mesas[i].artboardRect;      // [izquierda, arriba, derecha, abajo] en puntos
            hechos.push("  " + nombre + ".png  ->  " + cm(r[2] - r[0]) + " \u00d7 " + cm(r[1] - r[3]) +
                " cm = " + px(r[2] - r[0]) + " \u00d7 " + px(r[1] - r[3]) + " px");
        }
    } finally {
        app.userInteractionLevel = nivel;
        mesas.setActiveArtboardIndex(activa);
    }

    var texto = "PNG a " + PPI + " ppi, fondo transparente, en:\n" + carpeta + "\n\n" + hechos.join("\n") +
        "\n\nRevisa que cada PNG tenga esos p\u00edxeles (ancho \u00d7 alto).";
    alert(texto);
    return texto;
})();

// El texto final tambien es el resultado del script (lo recibe osascript o
// PowerShell cuando se ejecuta desde la terminal).
resultado;
