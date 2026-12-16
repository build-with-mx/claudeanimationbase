//@target illustrator
// ===========================================================================
// recolorear-vino.jsx - FXCKING STAR, graficos de la linea Reliq
//
// QUE HACE
//   Pinta de la tinta plana "Vino" (#6f1523, al 100 %) el RELLENO de todos
//   los trazados:
//     - de lo que tengas SELECCIONADO, o
//     - si no hay nada seleccionado, de la capa o grupo llamado "vino"
//       (asi se llaman en nuestros SVG abiertos en Illustrator).
//   Nunca toca nada que este dentro de una capa o grupo llamado "contorno",
//   aunque lo hayas seleccionado (puedes seleccionar todo con Ctrl/Cmd+A).
//   No cambia trazos (lineas), textos, imagenes, mascaras de recorte, guias,
//   ni lo que este bloqueado u oculto.
//   Si la tinta "Vino" no existe en el documento, la crea (igual que
//   tintas-reliq.jsx).
//
// COMO SE USA
//   Archivo > Secuencias de comandos > Otra secuencia de comandos...
//   (File > Scripts > Other Script...) y elige este archivo.
//   Siempre sobre una COPIA del archivo.
//   En la hoja de repeticion (fondo-reliquias-hoja.svg) los grupos no tienen
//   nombre: ahi selecciona primero lo que quieras pintar.
//
// NOTAS TECNICAS (Adobe Illustrator 2024 Scripting Reference: JavaScript)
//   - Un trazado compuesto comparte el relleno entre todas sus partes: basta
//     con pintar la primera (CompoundPathItem.pathItems[0]).
//   - Los nombres se comparan sin importar mayusculas: "Vino" = "vino".
//   - Archivo en ASCII a proposito; los acentos van con escapes \u.
// ===========================================================================

var resultado = (function () {
    // Igual que en tintas-reliq.jsx; si cambia alli, cambia aqui.
    var VINO = { nombre: "Vino", rgb: [111, 21, 35], cmyk: [0, 81, 68, 56] };
    var CAPA_VINO = "vino";
    var CAPA_CONTORNO = "contorno";

    var cuenta = { pintados: 0, saltados: 0, fallidos: 0 };

    function nombreDe(objeto) {
        try {
            return String(objeto.name).replace(/^\s+/, "").replace(/\s+$/, "").toLowerCase();
        } catch (e) {
            return "";
        }
    }

    // true si el objeto o alguno de sus contenedores se llama "contorno".
    function dentroDeContorno(objeto) {
        var p = objeto;
        while (p && p.typename !== "Document" && p.typename !== "Application") {
            if (nombreDe(p) === CAPA_CONTORNO) {
                return true;
            }
            p = p.parent;
        }
        return false;
    }

    // Devuelve el color "Vino al 100 %"; crea la tinta si falta.
    // Devuelve null si otra muestra ya usa el nombre "Vino".
    function tintaVino(doc) {
        var i, spot = null, c;
        for (i = 0; i < doc.spots.length; i++) {
            if (doc.spots[i].name === VINO.nombre) {
                spot = doc.spots[i];
            }
        }
        if (spot === null) {
            spot = doc.spots.add();
            try {
                spot.name = VINO.nombre;
            } catch (e) {
                spot.remove();
                return null;
            }
            if (spot.name !== VINO.nombre) {
                spot.remove();
                return null;
            }
            spot.colorType = ColorModel.SPOT;
            if (doc.documentColorSpace === DocumentColorSpace.CMYK) {
                c = new CMYKColor();
                c.cyan = VINO.cmyk[0];
                c.magenta = VINO.cmyk[1];
                c.yellow = VINO.cmyk[2];
                c.black = VINO.cmyk[3];
            } else {
                c = new RGBColor();
                c.red = VINO.rgb[0];
                c.green = VINO.rgb[1];
                c.blue = VINO.rgb[2];
            }
            spot.color = c;
            cuenta.tintaNueva = true;
        }
        var color = new SpotColor();
        color.spot = spot;
        color.tint = 100;
        return color;
    }

    function pintar(trazado, color) {
        try {
            trazado.fillColor = color;
            cuenta.pintados++;
        } catch (e) {
            cuenta.fallidos++;               // p. ej. dentro de una capa bloqueada
        }
    }

    // Recorre un objeto (o capa) y pinta los rellenos que encuentre.
    function recorrer(objeto, color) {
        var i, tipo = objeto.typename;

        if (nombreDe(objeto) === CAPA_CONTORNO) {
            return;                          // el contorno no se toca
        }
        if (tipo === "Layer") {
            if (!objeto.visible || objeto.locked) {
                cuenta.saltados++;
                return;
            }
            for (i = 0; i < objeto.pageItems.length; i++) {
                recorrer(objeto.pageItems[i], color);
            }
            for (i = 0; i < objeto.layers.length; i++) {
                recorrer(objeto.layers[i], color);
            }
            return;
        }
        if (objeto.hidden || objeto.locked) {
            cuenta.saltados++;
            return;
        }
        if (tipo === "GroupItem") {
            for (i = 0; i < objeto.pageItems.length; i++) {
                recorrer(objeto.pageItems[i], color);
            }
        } else if (tipo === "CompoundPathItem") {
            if (objeto.pathItems.length > 0 && objeto.pathItems[0].filled) {
                pintar(objeto.pathItems[0], color);
            } else {
                cuenta.saltados++;
            }
        } else if (tipo === "PathItem") {
            if (objeto.filled && !objeto.clipping && !objeto.guides) {
                pintar(objeto, color);
            } else {
                cuenta.saltados++;
            }
        } else {
            cuenta.saltados++;               // texto, imagen, simbolo...
        }
    }

    // Busca capas, subcapas y grupos llamados "vino" (sin entrar a "contorno").
    function buscarVino(contenedor, encontrados) {
        var i, hijo;
        for (i = 0; i < contenedor.layers.length; i++) {
            hijo = contenedor.layers[i];
            if (nombreDe(hijo) === CAPA_VINO) {
                encontrados.push(hijo);
            } else if (nombreDe(hijo) !== CAPA_CONTORNO) {
                buscarVino(hijo, encontrados);
            }
        }
        if (contenedor.typename === "Layer") {
            buscarEnGrupos(contenedor, encontrados);
        }
    }

    function buscarEnGrupos(contenedor, encontrados) {
        var i, hijo;
        for (i = 0; i < contenedor.groupItems.length; i++) {
            hijo = contenedor.groupItems[i];
            if (nombreDe(hijo) === CAPA_VINO) {
                encontrados.push(hijo);
            } else if (nombreDe(hijo) !== CAPA_CONTORNO) {
                buscarEnGrupos(hijo, encontrados);
            }
        }
    }

    // ----- Programa -----
    if (app.documents.length === 0) {
        alert("No hay ning\u00fan archivo abierto.");
        return "sin documento";
    }

    var doc = app.activeDocument;
    var sel = doc.selection;
    var objetivos = [];
    var origen, i;

    if (sel && sel.typename) {
        // Hay texto en edicion: selection es un texto, no una lista de objetos.
        alert("Est\u00e1s escribiendo dentro de un texto. Sal del texto (tecla Esc) y vuelve a ejecutar el script.");
        return "texto en edicion";
    }

    if (sel && sel.length > 0) {
        origen = "la selecci\u00f3n";
        for (i = 0; i < sel.length; i++) {
            if (!dentroDeContorno(sel[i])) {
                objetivos.push(sel[i]);
            }
        }
    } else {
        origen = "la capa/grupo \"vino\"";
        buscarVino(doc, objetivos);
        if (objetivos.length === 0) {
            alert("No hay nada seleccionado y no encontr\u00e9 ninguna capa ni grupo llamado \"vino\".\n" +
                "Selecciona lo que quieras pintar y vuelve a ejecutar el script.");
            return "sin objetivo";
        }
    }

    var color = tintaVino(doc);
    if (color === null) {
        alert("Ya hay una muestra llamada \"Vino\" que no es tinta plana.\n" +
            "Ejecuta tintas-reliq.jsx (o renombra esa muestra) y vuelve a intentarlo.");
        return "nombre Vino ocupado";
    }
    for (i = 0; i < objetivos.length; i++) {
        recorrer(objetivos[i], color);
    }
    app.redraw();

    var texto = "Relleno cambiado a la tinta \"Vino\" en " + origen + ":\n" +
        "  " + cuenta.pintados + " trazado(s) pintado(s)\n" +
        "  " + cuenta.saltados + " objeto(s) sin cambiar (sin relleno, texto, imagen, m\u00e1scara, bloqueado u oculto)" +
        (cuenta.fallidos > 0 ? "\n  " + cuenta.fallidos + " no se pudieron cambiar (\u00bfcapa bloqueada?)" : "") +
        (cuenta.tintaNueva ? "\n\nLa tinta \"Vino\" no exist\u00eda: se cre\u00f3." : "") +
        "\n\nLo que est\u00e1 dentro de \"contorno\" no se toc\u00f3.";
    alert(texto);
    return texto;
})();

// El texto final tambien es el resultado del script (lo recibe osascript o
// PowerShell cuando se ejecuta desde la terminal).
resultado;
