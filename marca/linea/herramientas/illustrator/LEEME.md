# Scripts para Illustrator (gráficos de la línea Reliq)

Tres scripts pequeños que hacen en un clic tareas repetidas con los gráficos que salen de
`marca/linea/reliq-chamarra/graficos/archivos/`. No instalan nada ni cambian Illustrator:
solo trabajan sobre el archivo que tengas abierto.

| Script | Qué hace | Qué no toca |
|---|---|---|
| `tintas-reliq.jsx` | Crea las tintas planas **Vino** (#6f1523) y **Contorno** (#140b0d) en tus muestras. Si ya existen, les corrige el color. | Ningún objeto del dibujo. |
| `recolorear-vino.jsx` | Pinta de **Vino** el relleno de todo lo que tengas seleccionado. Si no hay nada seleccionado, pinta la capa o el grupo llamado `vino`. Si falta la tinta Vino, la crea. | Todo lo que esté dentro de `contorno`, las líneas (trazos), los textos, las imágenes, las máscaras y lo bloqueado u oculto. |
| `exportar-png-300.jsx` | Guarda **cada mesa de trabajo** como PNG a 300 ppi, con fondo transparente y bordes duros (para DTF y DTG), en la misma carpeta que tu archivo. | El dibujo. Si ya hay un PNG con el mismo nombre, no lo borra: guarda otro con `-2`, `-3`… |

## Antes de empezar: trabaja siempre en una copia

Abre tu archivo y haz **Archivo > Guardar como…** con otro nombre (por ejemplo, `chamarra-prueba.ai`).
Si algo no te gusta, cierras esa copia sin guardar y tu original sigue igual. Puedes probar a
deshacer con Cmd+Z (Mac) o Ctrl+Z (Windows), pero lo seguro es la copia.

## Cómo ejecutar un script

1. Abre la copia en Illustrator.
2. Ve a **Archivo > Secuencias de comandos > Otra secuencia de comandos…**
   (en inglés: *File > Scripts > Other Script…*).
3. Elige el archivo `.jsx` de esta carpeta.
4. Al terminar sale un aviso con lo que hizo. Dale *Aceptar*.

## Orden recomendado

1. **Abre** el SVG (Archivo > Abrir), no lo coloques: así quedan las capas o grupos `vino` y
   `contorno` para editarlos.
2. `tintas-reliq.jsx`: deja listas las dos tintas.
3. `recolorear-vino.jsx`: si moviste colores, regresa todo el dibujo a Vino en un clic.
   Puedes seleccionar todo (Cmd/Ctrl+A): el contorno no se toca.
   En la hoja de repetición (`fondo-reliquias-hoja.svg`) los grupos no tienen nombre: ahí
   selecciona primero lo que quieras pintar.
4. Guarda la copia y ejecuta `exportar-png-300.jsx`.
   Lo que esté oculto no sale en el PNG: apaga la capa `contorno` si quieres la versión de una
   sola tinta.

## Revisa el PNG

Lo que le importa al taller son los **píxeles**: centímetros ÷ 2.54 × 300. El aviso final te dice
cuántos debe tener cada PNG. Para nuestras piezas:

| Pieza | Tamaño | Píxeles |
|---|---|---|
| Espalda | 30 × 38 cm | 3543 × 4488 |
| Manga | 8 × 45 cm | 945 × 5315 |
| Gorro | 9 × 12.5 cm | 1063 × 1476 |
| Clavos | 7.5 × 7.5 cm | 886 × 886 |
| Fondo (módulo) | 20 × 20 cm | 2362 × 2362 |

Si en las propiedades del PNG dice 72 ppi pero los píxeles coinciden, el archivo está bien
(no pudimos confirmar qué resolución anota Illustrator). Dime qué dice y lo anotamos aquí.

## Las tintas

| Tinta | Color | CMYK aproximado | Para qué |
|---|---|---|---|
| Vino | #6f1523 | C0 M81 Y68 K56 | todo el dibujo |
| Contorno | #140b0d | C0 M45 Y35 K92 | el borde oscuro de 0.9 a 1.4 mm |

El CMYK es solo para verlo en pantalla si tu documento es CMYK; sale de una fórmula simple.
En serigrafía, el taller iguala la tinta real.

## Si Claude trabaja en tu computadora

Con Remote Control o la app de escritorio, Claude puede ejecutar estos scripts por ti desde la
terminal, con Illustrator abierto. Siempre te va a preguntar antes. En Mac, la primera vez el
sistema te pide permiso para que la Terminal controle Illustrator (Ajustes del Sistema >
Privacidad y seguridad > Automatización).

## Illustrator (Beta) y la IA

Adobe tiene una conexión oficial para que herramientas de IA como Claude Code trabajen en el
documento abierto de **Illustrator (Beta)**: menú *MCP & Tools*. El comando que te da ahí lleva
una **clave secreta**: pégalo tú en tu propia terminal. No lo pegues en el chat ni lo guardes en
ningún archivo de este proyecto (el repositorio es público).
