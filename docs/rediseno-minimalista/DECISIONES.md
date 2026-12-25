# Rediseño minimalista (inspirado en Monkeytype) — decisiones

Vista previa: `qs -p ~/.local/share/quickshell-design/minimal` (Esc o "× cerrar"; se cierra solo a los 10 min).

- Paleta de siempre (#1a1b26, azul #7aa2f7, rojo #f7768e); solo la idea es de Monkeytype.
- Borde de 1 px en el propio borde del panel: sin el anillo inscrito a 10 px. Separadores de 1 px se mantienen.
- Paneles flotantes (wifi, audio, luz nocturna, bluetooth, teclado, actualizaciones…): ancho único de 340 px (380 se vio muy ancho).
- Radio 8 px en paneles, 6 px en el lanzador.
- Títulos en blanco y negrita; el azul solo para lo activo.
- Interruptores como texto `off / on`; deslizadores finos de 2 px con marca vertical.
- Notificaciones: una fila de 64 px, con icono de la app (cuadrito), sin botones.
- Lanzador: forma 2 (› azul, completado tenue, pista "tab", icono azul a la derecha), 42 px de alto, sin lista desplegable.
- Selección en listas verticales: barra vertical azul de 2x18 px a la izquierda (wifi, bluetooth, teclado, notas).
- Selección en listas horizontales (pestañas del audio, menú de energía): línea horizontal de 2 px bajo el texto.
- Menú de energía: se queda horizontal.
- Teclado: icono de la vista del teclado arriba a la derecha, sin fondo (solo al pasar el ratón); códigos cortos a la derecha de cada fila.

Plan al aplicarlo (3 PRs): 1) BarPopup + anchos de 380 px, 2) notificaciones, 3) lanzador, barra y paneles grandes.
Nada de esto está aplicado todavía a los módulos reales.
- Cabecera de todos los paneles: 44 px de alto, título de 15 px en negrita (audio con pestañas y calendario incluidos); una línea de apoyo opcional bajo el título (teclado).
- Audio: cabecera propia (título 'audio', 44 px) y debajo la fila de pestañas (salida / entrada / apps) con su subrayado.
- Audio: el interruptor off / on (sonido activo / silenciado) va en la cabecera como en los demás paneles; se quita la fila 'silenciar' de abajo. Pestañas salida/entrada/apps siguen en su fila bajo la cabecera (pendiente de decidir si se mejora).
- Teclado: la cabecera lleva solo el título y el icono; la distribución en uso se ve por la barra en la lista.
- Captura: opciones con el icono al lado del nombre (región, pantalla, ventana); la elegida en azul y subrayada con la línea horizontal (lista horizontal).
- Captura: barra compacta de 276 px (3 opciones de 84 px, 52 px de alto); la medida de la región va en una etiqueta junto al cursor, no en la barra.
- Captura: el panel se ajusta a su contenido (ancho y alto salen de las opciones, con 9 px de margen por lado); ya no tiene medidas fijas.
- Captura (final): icono al costado del nombre, panel de 44 px de alto ajustado al contenido, la elegida subrayada (la versión con el icono arriba se descartó).
- Captura (ajuste): altura igual a una cabecera (44 px + borde); cada opción es una celda con icono y nombre centrados en vertical; la elegida se subraya pegada al borde inferior; el ancho sale de las celdas.
- Captura: la línea de selección va justo bajo icono+nombre (3 px), con el ancho del grupo, sin pegarse al borde del panel.
- Polkit: diálogo centrado de 480 px (no es un panel de la barra): cabecera de 44 px con candado y título; cuerpo con el mensaje de la acción, usuario (con 'tab cambiar' si hay varios), campo de contraseña con borde azul y ojo, línea roja para errores; pie con 'cancelar esc' y 'autenticar ↵'.
- Polkit: la versión de 480 px y ~250 px de alto se descartó (fea y muy alta). En revisión 3 formas compactas (460 px de ancho, 70–130 px de alto); pendiente elegir.
- Polkit (final en preview): misma estructura que el actual (icono a la izquierda, contenido a la derecha, botones abajo a la derecha), 600 px de ancho, con el estilo nuevo: icono en cuadrito, campo con borde azul (rojo si hay error), botones con borde (cancelar gris, autenticar azul tenue). Las 3 formas compactas se descartaron.
- Polkit (ajuste): mínimo contenido (título, mensaje de una línea, campo y acciones en texto 'cancelar' / 'autenticar' en la misma fila del campo); el error sustituye al mensaje; unos 130 px de alto (100 se vio corto, 190 alto); sin línea de usuario (solo se mostraría con varios usuarios).
- Polkit (ajuste): el campo ocupa todo el ancho del contenido y 'cancelar' / 'autenticar' van debajo, alineados a la derecha (junto al campo dejaban mucho hueco); ~145 px de alto.
- Polkit (ajuste): el icono (candado) pasa a la línea del título, sin cuadrito ni columna propia; mensaje, campo y acciones ocupan todo el ancho (18 px de margen); ~138 px de alto.
- Polkit (ajuste): más respiro: margen lateral de 24 px, 24 px arriba, ~28 px entre título, mensaje, campo y acciones; campo de 36 px; ~175 px de alto.
- Polkit (ajuste final de altura): ~160 px (24 px de margen lateral, 22 arriba).
- Polkit (ajuste): un solo ritmo vertical: 20 px de margen arriba y abajo, 24 px a los lados y 12 px entre cada elemento (título, mensaje, campo, acciones); el alto sale de ese ritmo (~164 px).
- Polkit (ajuste): 16 px de margen arriba y abajo y 16 px entre cada elemento, para que el espacio entre el campo y las acciones sea igual al de las acciones al borde inferior.
- Pantallas: se recupera todo lo del panel real con el estilo nuevo (1020 px): cabecera con '2 de 2 activas'; editor de monitores a escala a la izquierda; a la derecha el nombre y modelo de la pantalla elegida y sus ajustes (resolución, frecuencia, escala, rotación, espejo de con ‹ valor ›; pantalla encendida/apagada y principal sí/no como texto); pie con restablecer / aplicar.
- Separadores: solo entre secciones (cabecera / cuerpo / pie), nunca entre filas del mismo grupo; en Pantallas se quitaron los 7 que separaban cada ajuste (quedan la de la cabecera, la vertical del editor y la del pie).
- Calendario: cabecera con mes en negrita y año en gris, ‹ › a la derecha; semana lun–dom en minúscula; seis semanas con los días de otros meses muy tenues y sáb/dom en gris; hoy en un recuadro azul de 6 px de radio; pie con la fecha completa y 'hoy' en azul.
- Centro de notificaciones: panel lateral de 340 px y de alto casi toda la pantalla (bajo la barra, ~1006 px en 1080 p), con la lista desplazable; en el preview va a la derecha de 'resto de módulos'.

## Orden del preview
- Arriba: paneles de 340 px en columnas (wifi/bluetooth/teclado, audio/actualizaciones/reloj, luz nocturna/calendario/¿conservar?, color/notificaciones sueltas) y el centro de notificaciones a la derecha.
- Abajo, "otros tamaños": lanzador, energía, polkit (normal y error), notas, pantallas, fondos, barra de captura.

## Migración (rama feat/quickshell-tema-minimalista)
- Aplicado a todos los módulos; el preview queda en docs/rediseno-minimalista del repo.
- Sin equivalente real todavía: luz nocturna (su rama no está mergeada), relojes del mundo del panel del reloj, "bloquear" en energía.
