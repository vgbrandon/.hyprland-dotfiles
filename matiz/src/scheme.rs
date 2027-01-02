use serde::Serialize;

use crate::color::{Lch, Rgb, hue_delta, purest_lightness};
use crate::extract::{Hue, Source};
use crate::harmony::{Harmony, Template};

/// Lo único que distingue un modo de otro; el claro será otra tabla.
struct Tones {
    background: f32,
    /// Hundido, panel elevado, elemento elevado y borde.
    surfaces: [f32; 4],
    /// Contraste APCA sobre el fondo de cada nivel de texto.
    text: f32,
    text_dim: f32,
    comment: f32,
    text_faint: f32,
    accent: f32,
    accent_contrast: f32,
    code_contrast: f32,
}

const DARK: Tones = Tones {
    background: 0.17,
    surfaces: [0.13, 0.21, 0.255, 0.33],
    // Más contraste cansa en sesiones largas.
    text: 79.0,
    text_dim: 57.0,
    comment: 45.0,
    text_faint: 24.0,
    accent: 0.74,
    accent_contrast: 42.0,
    code_contrast: 60.0,
};

#[derive(Serialize)]
pub struct Scheme {
    /// Ausente en imágenes sin color.
    #[serde(serialize_with = "template_name")]
    pub harmony: Option<Template>,
    pub background: Rgb,
    pub sunken: Rgb,
    pub surface: Rgb,
    pub surface_high: Rgb,
    pub border: Rgb,
    pub text: Rgb,
    pub text_dim: Rgb,
    /// Comentarios: se leen, al contrario que los adornos en `text_faint`.
    pub comment: Rgb,
    pub text_faint: Rgb,
    pub accent: Rgb,
    pub accent_dim: Rgb,
    pub on_accent: Rgb,
    pub secondary: Rgb,
    pub tertiary: Rgb,
    pub red: Rgb,
    pub orange: Rgb,
    pub yellow: Rgb,
    pub green: Rgb,
    pub cyan: Rgb,
    pub blue: Rgb,
    pub magenta: Rgb,
    /// Para resaltar código: los tres acentos y los dos colores más cercanos al tema que se distinguen de ellos.
    pub code: [Rgb; 5],
    /// Los 16 colores de la terminal.
    pub ansi: [Rgb; 16],
}

impl Serialize for Rgb {
    fn serialize<S: serde::Serializer>(&self, serializer: S) -> Result<S::Ok, S::Error> {
        serializer.collect_str(self)
    }
}

fn template_name<S: serde::Serializer>(template: &Option<Template>, serializer: S) -> Result<S::Ok, S::Error> {
    match template {
        Some(template) => serializer.collect_str(template),
        None => serializer.serialize_none(),
    }
}

/// De dónde sale cada color, para poder explicarlo.
pub struct Trace {
    /// Cuánto color se permite según la imagen, de 0 a 1.
    pub color: f32,
    pub accents: Accents,
    /// El tono de la imagen usado en cada color con significado, si lo tiene.
    pub semantic: [Option<Hue>; 7],
    /// El rojo antes de separarlo del acento.
    pub red: Rgb,
    pub code: Vec<&'static str>,
}

/// Contraste buscado para el texto, el texto tenue, los comentarios, los adornos, los acentos y el código.
pub const TARGETS: [f32; 6] =
    [DARK.text, DARK.text_dim, DARK.comment, DARK.text_faint, DARK.accent_contrast, DARK.code_contrast];

impl Scheme {
    pub fn dark(source: &Source) -> Self {
        Self::explained(source).0
    }

    pub fn explained(source: &Source) -> (Self, Trace) {
        build(source, &DARK)
    }
}

fn build(source: &Source, tones: &Tones) -> (Scheme, Trace) {
    // 0 en blanco y negro, 1 en cualquier imagen con color de verdad.
    let color = (source.colorfulness / 0.03).clamp(0.0, 1.0);
    let base = source.base;

    let tint = (0.01 + base.c * 0.12).min(0.03) * color;
    let surface = |l: f32| Lch::new(l, tint, base.h).to_rgb();
    let background = surface(tones.background);
    let [sunken, panel, high, border] = tones.surfaces.map(surface);

    let text_at = |chroma, contrast| Lch::new(0.4, chroma, base.h).lighten_to_contrast(background, contrast).to_rgb();

    let text = text_at(tint * 0.5, tones.text);
    let text_dim = text_at(tint * 1.2, tones.text_dim);

    let accents = accents(source);
    let [first, second, third] = accents.hues;
    // Sin color no hay tonos que distinguir: los acentos se separan por claridad.
    let accent_at = |hue: Hue, offset: f32| {
        let color = color.max(hue.presence);
        let chroma = (hue.c * 1.1).clamp(0.085, 0.175) * color;
        let lightness = tones.accent + (accent_lightness(tones.accent, hue.h) - tones.accent) * color;
        Lch::new(lightness + offset * (1.0 - color), chroma, hue.h)
            .lighten_to_contrast(background, tones.accent_contrast)
    };
    let accent = accent_at(first, 0.0);
    let secondary = accent_at(second, 0.12).to_rgb();
    let tertiary = accent_at(third, -0.1).to_rgb();

    let chroma = (base.c * 1.1).clamp(0.1, 0.15);
    let cast = Lch::new(tones.accent, chroma * color, base.h);
    let in_image = |(h, window): (f32, f32)| source.hues.iter().find(|hue| hue_delta(h, hue.h).abs() <= window).copied();
    let semantic = |(h, window): (f32, f32)| {
        let made = match in_image((h, window)) {
            Some(hue) => Lch::new(accent_lightness(tones.accent, hue.h), (hue.c * 1.1).clamp(0.09, 0.16), hue.h),
            None => Lch::new(accent_lightness(tones.accent, h), chroma, h).mix(cast, CAST),
        };
        Lch { c: made.c.max(0.075), ..made }.lighten_to_contrast(background, tones.accent_contrast)
    };
    let mut named = SEMANTIC.map(semantic);
    let original_red = named[0].to_rgb();
    named[0] = apart_from_accent(named, accent.to_rgb(), |c| c.contrast(background) >= tones.accent_contrast);
    let [red, orange, yellow, green, cyan, blue, magenta] = named.map(Lch::to_rgb);
    let bright = |c: Lch| Lch { l: (c.l + 0.07).min(0.92), ..c }.to_rgb();

    // El rojo queda fuera: en el código se leería como un error.
    let for_code = |c: Rgb| c.to_lch().lighten_to_contrast(background, tones.code_contrast).to_rgb();
    // El código también lleva texto normal y tenue: un color que se confunda con ellos no resalta nada.
    let apart = |c: &Rgb, code: &[Rgb]| {
        [text, text_dim].iter().chain(code).map(|p| p.distance(*c)).fold(f32::MAX, f32::min)
    };
    let mut code = Vec::with_capacity(5);
    let mut code_from = Vec::with_capacity(5);
    for (own, name) in [(accent.to_rgb(), "accent"), (secondary, "secondary"), (tertiary, "tertiary")] {
        let own = for_code(own);
        let lighter = |step: u8| {
            let own = own.to_lch();
            Lch { l: own.l + step as f32 * 0.01, ..own }.to_rgb()
        };
        if let Some(color) = (0..=MAX_LIFT).map(lighter).find(|c| apart(c, &code) >= CODE_DISTANCE) {
            code.push(color);
            code_from.push(name);
        }
    }
    while code.len() < 5 {
        let apart = |c: &Rgb| apart(c, &code);
        let candidates = [orange, yellow, green, cyan, blue, magenta].map(for_code);
        let familiar = candidates
            .into_iter()
            .zip(&SEMANTIC_NAMES[1..])
            .filter(|(c, _)| apart(c) >= CODE_DISTANCE)
            .min_by(|(a, _), (b, _)| a.distance(cast.to_rgb()).total_cmp(&b.distance(cast.to_rgb())));
        let farthest =
            || candidates.into_iter().zip(&SEMANTIC_NAMES[1..]).max_by(|(a, _), (b, _)| apart(a).total_cmp(&apart(b)));
        if let Some((color, name)) = familiar.or_else(farthest) {
            code.push(color);
            code_from.push(name);
        }
    }

    let comment = text_at(tint * 1.2, tones.comment);
    let text_faint = text_at(tint * 1.2, tones.text_faint);

    let scheme = Scheme {
        harmony: accents.harmony.map(|h| h.template),
        background,
        sunken,
        surface: panel,
        surface_high: high,
        border,
        text,
        text_dim,
        comment,
        text_faint,
        accent: accent.to_rgb(),
        accent_dim: Lch { l: accent.l * 0.6, c: accent.c * 0.75, ..accent }.to_rgb(),
        on_accent: sunken,
        secondary,
        tertiary,
        red,
        orange,
        yellow,
        green,
        cyan,
        blue,
        magenta,
        code: [code[0], code[1], code[2], code[3], code[4]],
        ansi: [
            high,
            red,
            green,
            yellow,
            blue,
            magenta,
            cyan,
            surface(0.83),
            // Aquí van las sugerencias de la consola, que hay que leer.
            comment,
            bright(named[0]),
            bright(named[3]),
            bright(named[2]),
            bright(named[5]),
            bright(named[6]),
            bright(named[4]),
            text,
        ],
    };
    let trace = Trace { color, accents, semantic: SEMANTIC.map(in_image), red: original_red, code: code_from };
    (scheme, trace)
}

/// Con la misma claridad para todos, el rojo se vuelve salmón y el amarillo, mostaza.
fn accent_lightness(l: f32, h: f32) -> f32 {
    l + (purest_lightness(h) - l) * 0.3
}

/// Tono de rojo, naranja, amarillo, verde, cian, azul y magenta, y cuánto puede alejarse el de la imagen
/// sin confundirse con el vecino.
pub const SEMANTIC: [(f32, f32); 7] =
    [(20.0, 14.0), (55.0, 10.0), (88.0, 12.0), (142.0, 22.0), (200.0, 22.0), (260.0, 22.0), (315.0, 22.0)];

pub const SEMANTIC_NAMES: [&str; 7] = ["red", "orange", "yellow", "green", "cyan", "blue", "magenta"];

/// Parte del tono dominante que se mezcla en los colores que la imagen no tiene, como si los bañara su luz.
const CAST: f32 = 0.2;

/// Diferencia mínima al añadir un color al código.
const CODE_DISTANCE: f32 = 0.08;

/// Centésimas de claridad que puede subir un acento para distinguirse en el código.
const MAX_LIFT: u8 = 6;

/// Diferencia mínima entre el rojo de error y el acento, y entre el rojo y los demás colores con significado.
const ERROR_DISTANCE: f32 = 0.1;
const NAMED_DISTANCE: f32 = 0.06;

/// Separación a partir de la que dos tonos se leen como colores distintos.
const DISTINCT: f32 = 40.0;

/// Más giro que este ya sería otro color, no el de la imagen.
const MAX_SHIFT: f32 = 30.0;

/// El rojo de `named`, movido lo justo para no confundirse con el acento. Cede el rojo porque el acento es
/// el color de la imagen.
fn apart_from_accent(named: [Lch; 7], accent: Rgb, readable: impl Fn(Rgb) -> bool) -> Lch {
    let red = named[0].to_rgb();
    if red.distance(accent) >= ERROR_DISTANCE {
        return named[0];
    }
    let others = named.map(Lch::to_rgb);
    let clear = |c: Rgb| others[1..].iter().all(|o| o.distance(c) >= NAMED_DISTANCE);
    // Fuera de estos tonos y claridades parecería fucsia, naranja o rosa: dejaría de leerse como un error.
    let reds = (12..=30).step_by(2).flat_map(|h| {
        (15..=25).step_by(2).flat_map(move |c| {
            (60..=74).step_by(2).map(move |l| Lch::new(l as f32 / 100.0, c as f32 / 100.0, h as f32).to_rgb())
        })
    });
    let usable: Vec<Rgb> = reds.filter(|&c| readable(c) && clear(c)).collect();
    usable
        .iter()
        .filter(|c| c.distance(accent) >= ERROR_DISTANCE)
        .min_by(|a, b| a.distance(red).total_cmp(&b.distance(red)))
        .or_else(|| usable.iter().max_by(|a, b| a.distance(accent).total_cmp(&b.distance(accent))))
        .map_or(named[0], |c| c.to_lch())
}

pub struct Accents {
    pub hues: [Hue; 3],
    /// Tono que tenía en la imagen cada uno; ausente si sale de la plantilla.
    pub origins: [Option<f32>; 3],
    pub harmony: Option<Harmony>,
}

/// Acento, secundario y terciario: tonos de la imagen encajados en su armonía y, si faltan, sacados de ella.
fn accents(source: &Source) -> Accents {
    let base = source.base;
    // Un detalle vivo que contrasta con el fondo luce más que otro matiz del mismo color.
    let score = |hue: &Hue| {
        let apart = (hue_delta(base.h, hue.h).abs() / 90.0).min(1.0);
        hue.weight.sqrt() * hue.c * (0.7 + 0.5 * apart)
    };
    let mut ranked = source.hues.clone();
    ranked.sort_by(|a, b| score(b).total_cmp(&score(a)));

    let first = ranked.first().copied().unwrap_or(base);
    let fitted = Harmony::fit(&source.histogram, first.h);
    let Some(harmony) = fitted.map(Harmony::widened) else {
        return Accents { hues: [first; 3], origins: [None; 3], harmony: None };
    };

    let mut picked = vec![first];
    let mut origins = [Some(first.h), None, None];
    for hue in ranked {
        let shift = harmony.shift(hue.h);
        let origin = hue.h;
        let hue = Hue { h: (hue.h + shift).rem_euclid(360.0), ..hue };
        let distinct = picked.iter().all(|p| hue_delta(p.h, hue.h).abs() >= DISTINCT);
        if picked.len() < 3 && shift.abs() <= MAX_SHIFT && distinct {
            origins[picked.len()] = Some(origin);
            picked.push(hue);
        }
    }
    while picked.len() < 3 {
        let hues: Vec<f32> = picked.iter().map(|p| p.h).collect();
        // Un tono inventado no está en la imagen: en una gris, se queda gris.
        picked.push(Hue { h: harmony.farthest(&hues), presence: 0.0, ..first });
    }
    Accents { hues: [picked[0], picked[1], picked[2]], origins, harmony: fitted }
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::extract::analyze;

    fn schemes() -> impl Iterator<Item = (f32, Scheme)> {
        (0..360).step_by(5).flat_map(|h| {
            [0.0, 0.05, 0.12, 0.25].map(|c| {
                let source = analyze(&vec![Lch::new(0.6, c, h as f32); 100]);
                (h as f32, Scheme::dark(&source))
            })
        })
    }

    #[test]
    fn readable_for_any_hue() {
        for (h, s) in schemes() {
            let text = s.text.contrast(s.background);
            assert!((78.0..=82.0).contains(&text), "texto {text}, tono {h}");
            assert!(s.text.contrast(s.surface_high) >= 74.0, "texto elevado, tono {h}");
            assert!(s.text_dim.contrast(s.background) >= 56.0, "texto tenue, tono {h}");
            assert!(s.text_dim.contrast(s.surface_high) >= 50.0, "texto tenue elevado, tono {h}");
            assert!(s.comment.contrast(s.background) >= 44.0, "comentario, tono {h}");
            for c in s.code {
                assert!(c.contrast(s.background) >= 59.0, "código {c}, tono {h}");
            }
            for c in [s.accent, s.secondary, s.tertiary] {
                assert!(c.contrast(s.background) >= 41.0, "acento {c}, tono {h}");
                assert!(s.on_accent.contrast(c) >= 40.0, "sobre acento {c}, tono {h}");
            }
            assert!(s.ansi[8].contrast(s.background) >= 44.0, "terminal atenuado, tono {h}");
            for c in &s.ansi[1..8] {
                assert!(c.contrast(s.background) >= 41.0, "terminal {c}, tono {h}");
            }
        }
    }

    #[test]
    fn semantic_colors_stay_recognizable() {
        for (h, s) in schemes() {
            for (color, expected) in [(s.red, 20.0), (s.yellow, 88.0), (s.green, 142.0), (s.blue, 260.0)] {
                assert!(hue_delta(expected, color.to_lch().h).abs() < 25.0, "{color}, tono {h}");
            }
        }
    }

    #[test]
    fn terminal_colors_differ() {
        for (h, s) in schemes() {
            for i in 1..7 {
                for j in i + 1..7 {
                    let distance = s.ansi[i].distance(s.ansi[j]);
                    assert!(distance >= 0.05, "{} y {}: {distance}, tono {h}", s.ansi[i], s.ansi[j]);
                }
            }
        }
    }

    #[test]
    fn error_differs_from_accent() {
        for (h, s) in schemes() {
            let distance = s.red.distance(s.accent);
            assert!(distance >= 0.055, "{} y {}: {distance}, tono {h}", s.red, s.accent);
        }
    }

    #[test]
    fn code_colors_differ() {
        for (h, s) in schemes() {
            for (i, a) in s.code.iter().enumerate() {
                for b in s.code[i + 1..].iter().chain([&s.text, &s.text_dim]) {
                    assert!(a.distance(*b) >= 0.05, "{a} y {b}: {}, tono {h}", a.distance(*b));
                }
            }
        }
    }

    #[test]
    fn vivid_detail_survives_gray() {
        let gray = Lch::new(0.5, 0.0, 0.0);
        for detail in [10, 30, 100] {
            let mut pixels = vec![gray; 1000 - detail];
            pixels.extend(vec![Lch::new(0.6, 0.2, 30.0); detail]);
            let s = Scheme::dark(&analyze(&pixels));
            assert!(s.accent.to_lch().c > 0.12, "{detail} de 1000: {}", s.accent);
            assert!(s.secondary.to_lch().c < s.accent.to_lch().c * 0.75, "{detail} de 1000: {}", s.secondary);
        }
    }

    #[test]
    fn noise_stays_neutral() {
        let mut pixels = vec![Lch::new(0.5, 0.0, 0.0); 900];
        pixels.extend(vec![Lch::new(0.5, 0.03, 100.0); 100]);
        assert!(Scheme::dark(&analyze(&pixels)).accent.to_lch().c < 0.03);
    }

    #[test]
    fn uses_the_red_of_the_image() {
        let mut pixels = vec![Lch::new(0.6, 0.15, 260.0); 900];
        pixels.extend(vec![Lch::new(0.6, 0.12, 30.0); 200]);
        let red = Scheme::dark(&analyze(&pixels)).red.to_lch();
        assert!(hue_delta(30.0, red.h).abs() < 3.0, "{}", red.h);
    }

    #[test]
    fn accent_prefers_vivid_detail() {
        let mut pixels = vec![Lch::new(0.35, 0.05, 260.0); 900];
        pixels.extend(vec![Lch::new(0.7, 0.18, 50.0); 100]);
        let accent = Scheme::dark(&analyze(&pixels)).accent.to_lch();
        assert!(hue_delta(50.0, accent.h).abs() < 5.0);
    }

    #[test]
    fn grayscale_stays_neutral() {
        let s = Scheme::dark(&analyze(&vec![Lch::new(0.5, 0.0, 0.0); 100]));
        assert!(s.background.to_lch().c < 0.003);
        assert!(s.accent.to_lch().c < 0.003);
        for (a, b) in [(s.accent, s.secondary), (s.accent, s.tertiary), (s.secondary, s.tertiary)] {
            assert!(a.distance(b) >= 0.07, "{a} y {b}");
        }
    }
}
