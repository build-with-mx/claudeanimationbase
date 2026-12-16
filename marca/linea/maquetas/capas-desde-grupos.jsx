//@target illustrator
// ===========================================================================
// capas-desde-grupos.jsx - FXCKING STAR, maquetas planas (marca/linea/maquetas)
//
// QUE HACE
//   Al abrir uno de nuestros SVG de maquetas, Illustrator deja todo dentro de
//   una sola capa ("Capa 1" / "Layer 1") con grupos llamados:
//     forro, color-prenda, sombras, costuras, detalles, contorno,
//     forro-guia, zona-estampado, rotulos
//   Este script crea UNA CAPA por cada uno de esos grupos, con el mismo
//   nombre y en el mismo orden (forro hasta abajo, rotulos hasta arriba), y
//   mete ahi el contenido del grupo. Los subgrupos (color-frente,
//   frente-manga-izq, zonas-espalda...) conservan su nombre.
//   Si queda vacia la capa original, la borra.
//   No cambia colores, lineas ni posiciones.
//
// COMO SE USA
//   1. Archivo > Abrir... y elige el SVG (por ejemplo svg/sudadera-gorro.svg).
//   2. Archivo > Guardar como... con otro nombre (.ai): trabaja en la copia.
//   3. Archivo > Secuencias de comandos > Otra secuencia de comandos...
//      (File > Scripts > Other Script...) y elige este archivo.
//
// NOTAS
//   - NO PROBADO en Illustrator real: solo se probo con un simulador en Node.
//   - Illustrator a veces cambia los nombres al importar ("color_x2D_prenda"
//     en lugar de "color-prenda", o agrega "_1_" al final). El script los
//     reconoce igual.
//   - Si lo corres dos veces no duplica nada: reutiliza las capas que ya
//     existen con esos nombres.
//   - Archivo en ASCII a proposito; los acentos van con escapes \u.
// ===========================================================================

var resultado = (function () {
    // De abajo hacia arriba, igual que en los SVG.
    var ORDEN = ["forro", "color-prenda", "sombras", "costuras", "detalles",
                 "contorno", "forro-guia", "zona-estampado", "rotulos"];

    if (app.documents.length === 0) {
        return "No hay ning\u00fan documento abierto. Abre primero el SVG de la maqueta.";
    }
    var doc = app.activeDocument;

    // Quita los cambios que Illustrator le hace a los id del SVG.
    function limpiar(nombre) {
        var s = String(nombre);
        s = s.replace(/_x([0-9A-Fa-f]{2,4})_/g, function (todo, hex) {
            return String.fromCharCode(parseInt(hex, 16));
        });
        s = s.replace(/_[0-9]+_$/, "");
        s = s.replace(/^\s+/, "").replace(/\s+$/, "");
        return s.toLowerCase();
    }

    function enOrden(nombre) {
        var i;
        for (i = 0; i < ORDEN.length; i++) {
            if (ORDEN[i] === nombre) {
                return i;
            }
        }
        return -1;
    }

    // Busca los grupos con nuestros nombres: directamente en una capa o un
    // nivel adentro (si Illustrator envolvio todo en un grupo sin nombre).
    // Si Illustrator los convirtio en subcapas, tambien las encuentra.
    var encontrados = [];   // [{ indice, grupo }]
    function revisar(contenedor, nivel) {
        var j, item, n, k;
        if (contenedor.layers) {
            for (j = 0; j < contenedor.layers.length; j++) {
                k = enOrden(limpiar(contenedor.layers[j].name));
                if (k >= 0) {
                    encontrados.push({ indice: k, grupo: contenedor.layers[j] });
                }
            }
        }
        for (j = 0; j < contenedor.groupItems.length; j++) {
            item = contenedor.groupItems[j];
            n = limpiar(item.name);
            k = enOrden(n);
            if (k >= 0) {
                encontrados.push({ indice: k, grupo: item });
            } else if (nivel === 0) {
                revisar(item, 1);
            }
        }
    }
    var capasOriginales = [];
    var i;
    for (i = 0; i < doc.layers.length; i++) {
        if (enOrden(limpiar(doc.layers[i].name)) < 0) {
            capasOriginales.push(doc.layers[i]);
        }
        if (doc.layers[i].locked) {
            doc.layers[i].locked = false;
        }
        revisar(doc.layers[i], 0);
    }

    function capaLlamada(nombre) {
        var j;
        for (j = 0; j < doc.layers.length; j++) {
            if (limpiar(doc.layers[j].name) === nombre) {
                return doc.layers[j];
            }
        }
        return null;
    }

    // Crea las capas de abajo hacia arriba: cada capa nueva queda encima.
    var movidos = 0, creadas = 0, faltan = [];
    var k, e, capa, grupo, hay;
    for (k = 0; k < ORDEN.length; k++) {
        capa = capaLlamada(ORDEN[k]);
        if (capa === null) {
            capa = doc.layers.add();
            capa.name = ORDEN[k];
            creadas++;
        } else {
            capa.zOrder(ZOrderMethod.BRINGTOFRONT);
        }
        hay = false;
        for (e = 0; e < encontrados.length; e++) {
            if (encontrados[e].indice !== k) {
                continue;
            }
            hay = true;
            grupo = encontrados[e].grupo;
            // Mueve el contenido conservando el orden: el de arriba primero,
            // cada uno al final (debajo) de lo ya movido.
            while (grupo.pageItems.length > 0) {
                grupo.pageItems[0].move(capa, ElementPlacement.PLACEATEND);
                movidos++;
            }
            // (solo si era subcapa) sus subcapas pasan a la capa nueva
            while (grupo.typename === "Layer" && grupo.layers.length > 0) {
                grupo.layers[0].move(capa, ElementPlacement.PLACEATEND);
                movidos++;
            }
            if (grupo.typename === "Layer" && grupo.locked) {
                grupo.locked = false;
            }
            grupo.remove();
        }
        if (!hay && capa.pageItems.length === 0 && capa.layers.length === 0) {
            faltan.push(ORDEN[k]);
        }
    }

    // Borra las capas originales que quedaron vacias.
    var borradas = 0;
    for (i = 0; i < capasOriginales.length; i++) {
        if (capasOriginales[i].pageItems.length === 0 && capasOriginales[i].layers.length === 0) {
            capasOriginales[i].remove();
            borradas++;
        }
    }

    var msg = "Listo.\n" + creadas + " capas nuevas, " + movidos + " objetos movidos";
    if (borradas > 0) {
        msg += ", " + borradas + " capa(s) vac\u00eda(s) borrada(s)";
    }
    msg += ".";
    if (faltan.length > 0) {
        msg += "\nNo encontr\u00e9 estos grupos (quedan como capas vac\u00edas): " + faltan.join(", ") + ".";
    }
    msg += "\nRevisa el panel Capas (Ventana > Capas).";
    return msg;
}());

alert(resultado);
