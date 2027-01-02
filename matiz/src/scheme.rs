use serde::Serialize;

use crate::color::{Lch, Rgb, hue_delta, purest_lightness};
use crate::extract::{Hue, Source};
use crate::harmony::{Harmony, Template};

/// Lo único que distingue un modo de otro; el claro será otra tabla.
struct Tones {
    background: f32,
    /// Hundido, panel elevado, elemento elevado y borde.
    surfaces: [f32; 4],
    text: f32,
    /// Contraste mínimo sobre el fondo de cada nivel de texto.
    dim_contrast: f32,
    faint_contrast: f32,
    accent: f32,
    accent_contrast: f32,
}

const DARK: Tones = Tones {
    background: 0.215,
    surfaces: [0.17, 0.25, 0.295, 0.37],
    text: 0.94,
    dim_contrast: 6.0,
    faint_contrast: 3.2,
    accent: 0.74,
    accent_contrast: 5.0,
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

impl Scheme {
    pub fn dark(source: &Source) -> Self {
        build(source, &DARK)
    }
}

fn build(source: &Source, tones: &Tones) -> Scheme {
    // 0 en blanco y negro, 1 en cualquier imagen con color de verdad.
    let color = (source.colorfulness / 0.03).clamp(0.0, 1.0);
    let base = source.base;

    let tint = (0.01 + base.c * 0.12).min(0.03) * color;
    let surface = |l: f32| Lch::new(l, tint, base.h).to_rgb();
    let background = surface(tones.background);
    let [sunken, panel, high, border] = tones.surfaces.map(surface);

    let text_at = |ratio| Lch::new(0.4, tint * 1.2, base.h).lighten_to_contrast(background, ratio).to_rgb();

    let ([first, second, third], harmony) = accents(source);
    let accent_at = |hue: Hue| {
        let chroma = (hue.c * 1.1).clamp(0.085, 0.175) * color;
        Lch::new(accent_lightness(tones.accent, hue.h), chroma, hue.h)
            .lighten_to_contrast(background, tones.accent_contrast)
    };
    let accent = accent_at(first);

    // Los colores con significado no salen de la imagen: se acercan a su acento sin dejar de reconocerse.
    let semantic_chroma = (accent.c * 0.95).clamp(0.09, 0.15);
    let semantic = |h: f32| {
        let shift = (hue_delta(h, first.h) * 0.15).clamp(-10.0, 10.0) * color;
        Lch::new(accent_lightness(tones.accent, h), semantic_chroma, h + shift)
            .lighten_to_contrast(background, tones.accent_contrast)
    };
    let named = [20.0, 55.0, 88.0, 142.0, 200.0, 260.0, 315.0].map(semantic);
    let [red, orange, yellow, green, cyan, blue, magenta] = named.map(Lch::to_rgb);
    let bright = |c: Lch| Lch { l: (c.l + 0.07).min(0.92), ..c }.to_rgb();

    let text = Lch::new(tones.text, tint * 0.5, base.h).to_rgb();
    let text_dim = text_at(tones.dim_contrast);
    let text_faint = text_at(tones.faint_contrast);

    Scheme {
        harmony,
        background,
        sunken,
        surface: panel,
        surface_high: high,
        border,
        text,
        text_dim,
        text_faint,
        accent: accent.to_rgb(),
        accent_dim: Lch { l: accent.l * 0.6, c: accent.c * 0.75, ..accent }.to_rgb(),
        on_accent: sunken,
        secondary: accent_at(second).to_rgb(),
        tertiary: accent_at(third).to_rgb(),
        red,
        orange,
        yellow,
        green,
        cyan,
        blue,
        magenta,
        ansi: [
            high,
            red,
            green,
            yellow,
            blue,
            magenta,
            cyan,
            surface(0.83),
            text_faint,
            bright(named[0]),
            bright(named[3]),
            bright(named[2]),
            bright(named[5]),
            bright(named[6]),
            bright(named[4]),
            text,
        ],
    }
}

/// Con la misma claridad para todos, el rojo se vuelve salmón y el amarillo, mostaza.
fn accent_lightness(l: f32, h: f32) -> f32 {
    l + (purest_lightness(h) - l) * 0.3
}

/// Separación a partir de la que dos tonos se leen como colores distintos.
const DISTINCT: f32 = 40.0;

/// Más giro que este ya sería otro color, no el de la imagen.
const MAX_SHIFT: f32 = 30.0;

/// Acento, secundario y terciario: tonos de la imagen encajados en su armonía y, si faltan, sacados de ella.
fn accents(source: &Source) -> ([Hue; 3], Option<Template>) {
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
        return ([first; 3], None);
    };

    let mut picked = vec![first];
    for hue in ranked {
        let shift = harmony.shift(hue.h);
        let hue = Hue { h: (hue.h + shift).rem_euclid(360.0), ..hue };
        let distinct = picked.iter().all(|p| hue_delta(p.h, hue.h).abs() >= DISTINCT);
        if picked.len() < 3 && shift.abs() <= MAX_SHIFT && distinct {
            picked.push(hue);
        }
    }
    while picked.len() < 3 {
        let hues: Vec<f32> = picked.iter().map(|p| p.h).collect();
        picked.push(Hue { h: harmony.farthest(&hues), ..first });
    }
    ([picked[0], picked[1], picked[2]], fitted.map(|h| h.template))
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
            assert!(s.text.contrast(s.surface_high) >= 7.0, "texto, tono {h}");
            assert!(s.text_dim.contrast(s.background) >= 5.9, "texto tenue, tono {h}");
            assert!(s.text_dim.contrast(s.surface_high) >= 4.0, "texto tenue elevado, tono {h}");
            for c in [s.accent, s.secondary, s.tertiary] {
                assert!(c.contrast(s.background) >= 4.9, "acento {c}, tono {h}");
                assert!(s.on_accent.contrast(c) >= 5.0, "sobre acento {c}, tono {h}");
            }
            for c in &s.ansi[1..8] {
                assert!(c.contrast(s.background) >= 4.9, "terminal {c}, tono {h}");
            }
        }
    }

    #[test]
    fn semantic_colors_stay_recognizable() {
        for (h, s) in schemes() {
            for (color, expected) in [(s.red, 20.0), (s.yellow, 88.0), (s.green, 142.0), (s.blue, 260.0)] {
                assert!(hue_delta(expected, color.to_lch().h).abs() < 14.0, "{color}, tono {h}");
            }
        }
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
    }
}
