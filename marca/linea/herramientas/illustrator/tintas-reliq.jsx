//@target illustrator
// ===========================================================================
// tintas-reliq.jsx - FXCKING STAR, graficos de la linea Reliq
//
// QUE HACE
//   Crea en el documento abierto dos tintas planas (muestras "spot"):
//     Vino      #6f1523  -> todo el dibujo
//     Contorno  #140b0d  -> el anillo oscuro de 0.9-1.4 mm alrededor
//   Si ya existen con ese nombre, solo corrige su color y las deja como tinta
//   plana. No mueve ni pinta ningun objeto: lo que ya use esas muestras cambia
//   solo, porque una tinta plana es un color global.
//
// COMO SE USA
//   Archivo > Secuencias de comandos > Otra secuencia de comandos...
//   (File > Scripts > Other Script...) y elige este archivo.
//   Siempre sobre una COPIA del archivo.
//
// NOTAS TECNICAS (Adobe Illustrator 2024 Scripting Reference: JavaScript,
// objetos Spot, Spots y SpotColor)
//   - El color de una tinta tiene que estar en el mismo espacio de color que
//     el documento (RGB o CMYK); si no, Illustrator da error. Por eso el
//     script mira el documento y elige uno u otro.
//   - Los valores CMYK son APROXIMADOS: salen de una formula simple desde el
//     RGB, sin perfil de color. Solo sirven para ver en pantalla; en
//     serigrafia el taller iguala la tinta real.
//   - Archivo en ASCII a proposito (sin acentos): los textos con acento van
//     escritos con escapes \u para que Illustrator los lea igual en Mac y
//     en Windows.
// ===========================================================================

var resultado = (function () {
    // Las dos tintas de la casa. Si cambian, cambia tambien recolorear-vino.jsx.
    var TINTAS = [
        { nombre: "Vino",     hex: "#6f1523", rgb: [111, 21, 35], cmyk: [0, 81, 68, 56] },
        { nombre: "Contorno", hex: "#140b0d", rgb: [20, 11, 13],  cmyk: [0, 45, 35, 92] }
    ];

    function colorRGB(v) {
        var c = new RGBColor();
        c.red = v[0];
        c.green = v[1];
        c.blue = v[2];
        return c;
    }

    function colorCMYK(v) {
        var c = new CMYKColor();
        c.cyan = v[0];
        c.magenta = v[1];
        c.yellow = v[2];
        c.black = v[3];
        return c;
    }

    // Busca una tinta por su nombre exacto; devuelve null si no existe.
    // doc.spots tambien guarda colores globales de proceso y [Registration].
    function buscarTinta(documento, nombre) {
        var j;
        for (j = 0; j < documento.spots.length; j++) {
            if (documento.spots[j].name === nombre) {
                return documento.spots[j];
            }
        }
        return null;
    }

    // Crea la tinta si falta y le pone color y tipo "tinta plana".
    function ponerTinta(documento, tinta, cmyk) {
        var spot = buscarTinta(documento, tinta.nombre);
        var nueva = (spot === null);

        if (nueva) {
            spot = documento.spots.add();
            try {
                spot.name = tinta.nombre;
            } catch (e) {
                spot.remove();
                return "  " + tinta.nombre + ": NO se pudo crear (" + e.message + ").";
            }
            // Si ya hay otra muestra (no global) con ese nombre, Illustrator
            // podria renombrar la nueva; en ese caso se borra y se avisa.
            if (spot.name !== tinta.nombre) {
                spot.remove();
                return "  " + tinta.nombre + ": NO se cre\u00f3; ya hay otra muestra con ese nombre. " +
                    "Ren\u00f3mbrala o b\u00f3rrala y repite.";
            }
        }

        // Mismo orden que el ejemplo de Adobe: nombre, tipo, color.
        spot.colorType = ColorModel.SPOT;
        spot.color = cmyk ? colorCMYK(tinta.cmyk) : colorRGB(tinta.rgb);

        return "  " + tinta.nombre + " " + tinta.hex + ": " + (nueva ? "creada" : "actualizada") +
            (cmyk ? " (C" + tinta.cmyk[0] + " M" + tinta.cmyk[1] + " Y" + tinta.cmyk[2] + " K" + tinta.cmyk[3] + ")" : "");
    }

    // ----- Programa -----
    if (app.documents.length === 0) {
        alert("No hay ning\u00fan archivo abierto.\nAbre una copia de tu dise\u00f1o y vuelve a ejecutar el script.");
        return "sin documento";
    }

    var doc = app.activeDocument;
    var esCMYK = (doc.documentColorSpace === DocumentColorSpace.CMYK);
    var lineas = [];
    var i;

    for (i = 0; i < TINTAS.length; i++) {
        lineas.push(ponerTinta(doc, TINTAS[i], esCMYK));
    }

    var texto = "Tintas planas en \"" + doc.name + "\" (documento " + (esCMYK ? "CMYK" : "RGB") + "):\n" +
        lineas.join("\n") +
        (esCMYK ? "\n\nCMYK aproximado: el taller iguala la tinta real." : "");
    alert(texto);
    return texto;
})();

// El texto final tambien es el resultado del script (lo recibe osascript o
// PowerShell cuando se ejecuta desde la terminal).
resultado;
