# matiz

Genera la paleta del escritorio a partir de una imagen. Nombre provisional.

```
cargo run --release -- show <imagen>          # muestras de color en la terminal
cargo run --release -- show --json <imagen>   # para otros programas
cargo run --release -- apply <imagen>         # guarda la paleta y rellena las plantillas
cargo test
```

Lee JPEG, PNG, WebP y GIF.

## Informe gráfico

```
qs -p report
```

Muestra en una ventana cómo se llega de la imagen al tema: tonos, plantilla de Matsuda, acentos, contraste y una maqueta del escritorio. Empieza con el fondo actual; el botón «Cargar imagen», la tecla `O` o arrastrar un archivo muestran otra, sin cambiar el tema puesto. Los datos salen de `matiz explain <imagen>`, el mismo cálculo que usa `apply`.

Necesita quickshell, awww y zenity, y ffmpeg para las imágenes WebP.

## Plantillas

`apply` guarda la paleta en `~/.local/state/matiz/palette.json` y rellena las plantillas de `~/.config/matiz/config.toml`:

```toml
[[template]]
input = "templates/zed.json"                  # relativa a ~/.config/matiz
output = "~/.config/zed/themes/matiz.json"
fade = true                                   # opcional
reload = ["pkill", "-USR1", "-x", "kitty"]   # opcional; este es el de kitty
```

En la plantilla, `{{ accent }}` es el color (`#rrggbb`) y `{{ accent 20% }}`, el color con esa opacidad (`#rrggbbaa`). Valen todos los nombres que muestra `show --json`, y `ansi0` a `ansi15` y `code0` a `code4`. `fade` lleva el archivo al tema nuevo en diez pasos durante un segundo: sirve para programas que recargan solos pero no animan el cambio, como Zed. `reload` es la orden que avisa a los programas que no vigilan su archivo; con `fade`, se ejecuta en cada paso.

kitty relee toda su configuración al recargar, así que pierde el zoom de letra de las ventanas abiertas.

| Programas | Qué se genera | Con el programa abierto |
|---|---|---|
| Zed, kitty | Tema completo | Cambia con fundido |
| GTK 3 (Thunar, selector de archivos) | Colores del tema «Matiz», que parte de `adw-gtk3-dark` | Cambia de golpe |
| Firefox | Nada: unas hojas de estilo fijas (`~/.config/matiz/firefox`) usan los colores de GTK | Cambia con fundido |
| Qt (con `qt6ct`) | Paleta | Cambia a los pocos segundos |
| GTK 4 | Colores de libadwaita | Hay que reabrirlo |
| KDE (Dolphin) | Esquema de colores | Hay que reabrirlo |

Si una plantilla falla, se avisa con su línea y las demás se generan igual.

## Objetivos

1. **Legible siempre**, sea cual sea la imagen.
2. **Fiel a la imagen**: el tema debe parecer sacado de ella.
3. **Coherente**: los colores combinan entre sí.
4. **Con significado estable**: un error se ve como un error con cualquier fondo.

Cuando chocan, manda el primero de la lista que esté en juego.

## Cómo funciona

| Paso | Archivo | Qué hace |
|---|---|---|
| Análisis | `src/extract.rs` | Reduce la imagen a 256 px y reparte sus tonos en una rueda de 360° |
| Armonía | `src/harmony.rs` | Busca la plantilla de Matsuda que mejor explica esos tonos |
| Paleta | `src/scheme.rs` | Asigna tono, claridad y croma a cada papel |
| Plantillas | `src/template.rs` | Guarda la paleta y genera los archivos de cada programa |
| Color | `src/color.rs` | Conversiones sRGB ↔ OKLCH, contraste y ajuste a la gama |

### Análisis

Hay dos recuentos de la rueda de color. En uno cada píxel pesa según su croma, y gana lo que ocupa **superficie**: de ahí sale el tono del fondo. En el otro pesa el croma al cuadrado, y gana lo **vivo**: de ahí salen los acentos. Los píxeles casi negros, casi blancos o casi grises apenas cuentan, porque su tono no se ve.

### Fondo y texto

- El fondo tiene claridad fija (0,17) y un tinte leve del tono dominante, con croma máximo de 0,03.
- Las superficies son el mismo tinte con otras claridades.
- Cada nivel de texto se aclara hasta su contraste APCA sobre el fondo:

  | Papel | Contraste | Uso |
  |---|---|---|
  | `text` | 79 | Texto normal. Por encima de 90 deslumbra en sesiones largas |
  | `text_dim` | 57 | Texto secundario, palabras clave y puntuación |
  | `comment` | 45 | Comentarios y texto atenuado de la terminal: se leen sin competir con el resto |
  | `text_faint` | 24 | Adornos: números de línea, autor de la línea |

### Acentos

- El principal se elige por presencia y viveza, con ventaja si contrasta con el tono del fondo.
- El secundario y el terciario son otros tonos de la imagen, movidos 30° como máximo para encajar en la armonía. Si no hay bastantes, salen de la plantilla.
- El croma depende del propio tono, no de la media de la imagen: un detalle vivo sobre gris conserva su color. Los tonos inventados sí siguen la media.
- La claridad se acerca un 30 % a la que da el color más puro de cada tono. Con una claridad única, el rojo se vuelve salmón y el amarillo, mostaza.

### Colores con significado

Rojo, naranja, amarillo, verde, cian, azul y magenta, que también son los de la terminal:

- Si la imagen tiene ese color, se usa el suyo.
- Si no, se crea mezclando un 20 % del tono dominante, como si lo bañara su luz: en una imagen amarilla el rojo tira a naranja y el azul se apaga.

Si el rojo se parece demasiado al acento, se mueve a otro rojo intenso, sin llegar al fucsia ni al naranja. Cede el rojo porque el acento es el color de la imagen.

### Código

`code0` a `code4` sirven para resaltar código. Los tres primeros son los acentos; los otros dos, los colores con significado más cercanos al tema que se distingan de ellos. El rojo con significado no se usa, porque se leería como un error. Todos se aclaran hasta un contraste de 60. Un acento que aun así se confunda con otro color o con el texto se sustituye por uno con significado.

Para no cansar la vista se colorea poco: `code0` queda para las definiciones, y las palabras clave van en `text_dim`, porque son muchas y se reconocen sin color.

### Garantías comprobadas por las pruebas

Se recorre toda la rueda de color con cuatro niveles de croma:

| Par | Contraste APCA |
|---|---|
| Texto sobre fondo | de 78 a 82 |
| Texto sobre superficie elevada | 74 o más |
| Texto tenue sobre fondo | 56 o más |
| Texto tenue sobre superficie elevada | 50 o más |
| Comentarios sobre fondo | 44 o más |
| Colores de código sobre fondo | 59 o más |
| Acentos y colores de terminal sobre fondo | 41 o más |
| Texto sobre acento | 40 o más |

| Par | Distancia OKLab mínima |
|---|---|
| Rojo de error y acento | 0,055 |
| Colores de código entre sí y con el texto | 0,05 |
| Colores de terminal entre sí | 0,05 |

## Teorías usadas

| Teoría | Para qué | Límite |
|---|---|---|
| OKLCH (Ottosson) | Cambiar tono, claridad y croma por separado | Describe colores aislados, no lo que los rodea |
| Contraste APCA | Legibilidad | No es una norma oficial; WCAG 2 sí, pero falla con fondos oscuros |
| Contrastes de tono y cantidad (Itten) | Fondo amplio y apagado, acento pequeño y vivo | Es una guía, no una fórmula |
| Plantillas de Matsuda, ajustadas como Cohen-Or et al. (2006) | Elegir secundario y terciario | Solo miran el tono |

Las plantillas son un criterio, no una prueba de belleza: O'Donovan et al. (2011) encontraron que predicen mal qué paletas prefiere la gente. Por eso la imagen manda y la plantilla solo ajusta.

## Limitaciones medidas

Medidas con 42 fondos reales y algunas imágenes sintéticas:

- **Con un acento rojo intenso, el error queda cerca.** La distancia OKLab baja hasta 0,058 en uno de los 42. Separarlo más lo volvería fucsia o naranja, y dejaría de leerse como un error.
- **En imágenes casi grises el código lleva colores que la imagen no tiene** (3 de 42): entre el texto tenue y el normal no caben más grises distinguibles.
- **Algunos colores de terminal quedan cerca** en imágenes poco saturadas (distancia mínima 0,047).

## Qué se puede mejorar

### Prioridad alta

- [ ] **Distancia mínima entre colores de terminal**, no solo contraste con el fondo.

### Fidelidad a la imagen

- [ ] **Importancia visual.** Hoy un píxel de una esquina pesa igual que uno de la cara del personaje. Dar más peso al sujeto, al centro o a las zonas con más contraste.
- [ ] **Agrupar en tres dimensiones.** La rueda solo ve tonos: no distingue un marrón de un naranja ni un azul marino de un celeste. Agrupar en OKLab conservaría también su claridad.
- [ ] **Conservar el carácter.** Una imagen pastel y una de neón con los mismos tonos deberían dar temas distintos. Hoy solo cambia algo el croma.
- [ ] **Perfiles de color.** Se supone sRGB; una imagen en Display P3 o Adobe RGB se lee algo apagada.
- [ ] **GIF animados.** Solo cuenta el primer fotograma.
- [ ] **Varios monitores.** Falta decidir qué imagen manda si cada pantalla tiene un fondo distinto.

### Armonía

- [ ] **Armonía de claridad y croma.** Matsuda también clasificó los tonos en ese sentido, y aquí solo se usan sus plantillas de tono.
- [ ] **No perder un tono importante.** Al encajar la plantilla puede salir un color que está en la imagen: en los fondos de prueba, a veces el naranja cede su sitio a un rosa. Medir la pérdida y preferir el tono real si es grande.
- [ ] **Comparar ruedas.** Las plantillas se pensaron para otra rueda de color; aquí se aplican sobre los tonos de OKLCH, donde los ángulos no coinciden.
- [ ] **Revisar los valores elegidos a ojo**: `WIDTH_COST`, `MAX_MISS`, `MAX_SHIFT` y `DISTINCT`.
- [ ] **Plantillas i e I.** Se ensanchan a V y X porque no caben tres acentos distintos. Otra salida es un tema de un solo tono, con acentos que varíen en claridad y croma.

### Imágenes monocromáticas

Son dos casos distintos, y conviene tratarlos aparte.

**Sin color (blanco y negro).** El tema sale neutro, sin inventar un tono:

- [ ] Permitir un acento elegido por el usuario.
- [ ] No amplificar el ruido: en un JPEG gris, un matiz residual de compresión puede decidir el tinte.
- [ ] Evitar el salto entre «gris» y «con color»: dos imágenes casi iguales no deberían dar temas muy distintos.

**Un solo tono (todo azul, sepia).** Hay color, pero no variedad:

- [ ] Dar más peso a la diferencia de claridad que a tonos vecinos que la imagen no tiene.
- [ ] Ofrecer un acento complementario como opción, para quien prefiera contraste a fidelidad.

### Temas más serios y elegantes

Lo que suele dar aspecto sobrio es la contención: menos croma, menos colores y más aire entre claridades. Se plantea como variantes de la misma paleta:

| Variante | Idea |
|---|---|
| `natural` | La actual |
| `sobria` | Croma de los acentos a la mitad, fondo casi neutro y un solo acento visible |
| `tinta` | Fondo más oscuro y neutro, texto algo cálido y acento solo en lo activo |
| `viva` | Más croma y fondo más teñido |

- [ ] Usar el acento en poca superficie. La regla 60-30-10 (fondo, superficies, acento) es un buen punto de partida.
- [ ] Apagar también los colores con significado en `sobria`, sin perder su distancia mínima.
- [ ] Evitar tintes que ensucian el fondo: amarillos y verdes muy oscuros tienden a verse oliva o barro. Reducir el croma del fondo según el tono.
- [ ] Ajustar la intensidad con un número, además de las variantes.

### Lo que las teorías no cubren

- **Contraste simultáneo.** Un gris junto a un azul parece amarillento. Aquí cada color se calcula sin mirar a sus vecinos.
- **Color y brillo percibidos** (efecto Helmholtz-Kohlrausch). Los colores muy saturados parecen más claros de lo que dice OKLCH, así que un acento azul o magenta puede destacar más que otro de igual claridad.
- **Tamaño.** El mismo color se ve más débil en un icono fino que en un botón relleno.
- **Entorno.** El fondo ideal cambia con la luz de la habitación, el brillo del monitor y la luz nocturna, que apaga los azules.
- **Transparencias.** El contraste se garantiza sobre fondo sólido; sobre un panel translúcido depende de la imagen de detrás.
- **Gusto y asociación.** Ninguna fórmula sabe que unas hojas rojas sugieren otoño o que un personaje tiene un color propio. Hace falta poder corregir el resultado a mano.

### Accesibilidad

- [ ] **Daltonismo.** Simular las formas más comunes y comprobar que rojo y verde se distinguen, al menos por claridad.
- [ ] **Variante de alto contraste.**

### Modo claro

Está previsto como otra tabla `Tones`, pero no basta con invertir claridades:

- [ ] `lighten_to_contrast` solo aclara; hace falta la operación contraria.
- [ ] Los acentos deben ser más oscuros, y el amarillo pierde su aspecto al oscurecerlo.
- [ ] Las superficies elevadas se distinguen por sombra más que por claridad.
- [ ] Los 16 colores de la terminal necesitan su propia asignación.

### Control y evaluación

- [ ] Fijar o corregir a mano el acento de una imagen y recordarlo.
- [ ] Elegir entre varios acentos candidatos en vez de recibir solo uno.
- [ ] Suavizar la transición entre un tema y el siguiente.
- [ ] Conjunto fijo de imágenes de referencia, con licencia libre, para ver qué cambia con cada ajuste.
- [ ] Hoja comparativa de antes y después como parte del proyecto.

## Siguientes etapas

1. Hyprland.
2. Modo claro.
3. Repositorio propio.

## Referencias

- Björn Ottosson, *A perceptual color space for image processing* (2020).
- Yutaka Matsuda, *Color Design* (1995).
- Cohen-Or, Sorkine, Gal, Leyvand y Xu, *Color Harmonization* (SIGGRAPH 2006).
- O'Donovan, Agarwala y Hertzmann, *Color Compatibility from Large Datasets* (SIGGRAPH 2011).
- Johannes Itten, *El arte del color* (1961).
- Andrew Somers, *APCA*, versión 0.0.98G-4g.
