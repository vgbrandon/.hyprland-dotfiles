use std::path::Path;

use image::{ImageError, ImageReader};

use crate::color::{Lch, Rgb, hue_delta};

/// Un tono presente en la imagen.
#[derive(Clone, Copy, Debug)]
pub struct Hue {
    pub h: f32,
    /// Croma de la parte más viva de ese tono.
    pub c: f32,
    /// Parte del color de la imagen que cae en este tono, de 0 a 1.
    pub weight: f32,
    /// Cuánto se ve ese tono por sí mismo, aunque el resto de la imagen sea gris: de 0 (ruido) a 1.
    pub presence: f32,
}

#[derive(Debug)]
pub struct Source {
    /// Tono que tiñe la mayor superficie.
    pub base: Hue,
    /// Tonos que destacan, del más llamativo al menos.
    pub hues: Vec<Hue>,
    /// Peso de cada grado de la rueda, dando más a los colores vivos.
    pub histogram: [f32; 360],
    /// Lo mismo, contando sobre todo la superficie.
    pub surface: [f32; 360],
    /// Croma medio: cerca de 0 en imágenes en blanco y negro.
    pub colorfulness: f32,
}

/// Por debajo, el tono es ruido de compresión.
const MIN_CHROMA: f32 = 0.02;

/// Croma y parte de la imagen a partir de los que un detalle llama la atención.
const DETAIL_CHROMA: f32 = 0.05;
const DETAIL_AREA: f32 = 0.005;

pub fn load(path: &Path) -> Result<Vec<Lch>, ImageError> {
    let image = ImageReader::open(path)?.with_guessed_format()?.decode()?;
    let pixels = image
        .thumbnail(256, 256)
        .to_rgba8()
        .pixels()
        .filter(|p| p[3] > 127)
        .map(|p| Rgb(p[0], p[1], p[2]).to_lch())
        .collect();
    Ok(pixels)
}

pub fn analyze(pixels: &[Lch]) -> Source {
    let colorfulness = pixels.iter().map(|p| p.c).sum::<f32>() / pixels.len().max(1) as f32;
    // El exponente decide qué manda: 1 la superficie, 2 la viveza.
    let surface = histogram(pixels, 1.0);
    let base = peaks(pixels, &surface).first().copied();
    let histogram = histogram(pixels, 2.0);
    let hues = peaks(pixels, &histogram);
    Source {
        base: base.unwrap_or(Hue { h: 270.0, c: 0.0, weight: 0.0, presence: 0.0 }),
        hues,
        histogram,
        surface,
        colorfulness,
    }
}

/// En casi negro o casi blanco el tono apenas se ve.
fn visibility(l: f32) -> f32 {
    ((l - 0.12) / 0.2).clamp(0.0, 1.0) * ((1.0 - l) / 0.08).clamp(0.0, 1.0)
}

fn histogram(pixels: &[Lch], exponent: f32) -> [f32; 360] {
    let mut bins = [0.0f32; 360];
    for p in pixels.iter().filter(|p| p.c > MIN_CHROMA) {
        bins[p.h as usize % 360] += p.c.powf(exponent) * visibility(p.l);
    }
    bins
}

fn peaks(pixels: &[Lch], bins: &[f32; 360]) -> Vec<Hue> {
    let total: f32 = bins.iter().sum();
    if total <= 0.0 {
        return Vec::new();
    }

    let kernel: Vec<f32> = (-30..=30).map(|d| (-((d * d) as f32) / (2.0 * 10.0 * 10.0)).exp()).collect();
    let smooth: Vec<f32> = (0..360)
        .map(|i| kernel.iter().enumerate().map(|(k, w)| w * bins[(i + 330 + k) % 360]).sum())
        .collect();

    let mut found: Vec<Hue> = (0..360)
        .filter(|&i| smooth[i] > smooth[(i + 359) % 360] && smooth[i] >= smooth[(i + 1) % 360])
        .map(|i| {
            let weight = (-20i32..=20).map(|d| bins[(i as i32 + d).rem_euclid(360) as usize]).sum::<f32>() / total;
            let (c, presence) = vividness(pixels, i as f32);
            Hue { h: i as f32, c, weight, presence }
        })
        .filter(|hue| hue.weight > 0.02)
        .collect();
    found.sort_by(|a, b| b.weight.total_cmp(&a.weight));
    found
}

/// Croma de la parte más viva de un tono y su presencia.
fn vividness(pixels: &[Lch], h: f32) -> (f32, f32) {
    let mut chroma: Vec<f32> = pixels
        .iter()
        .filter(|p| p.c > MIN_CHROMA && visibility(p.l) > 0.3 && hue_delta(h, p.h).abs() < 20.0)
        .map(|p| p.c)
        .collect();
    if chroma.is_empty() {
        return (0.0, 0.0);
    }
    let i = chroma.len() * 85 / 100;
    let vivid = *chroma.select_nth_unstable_by(i, f32::total_cmp).1;
    // Solo cuenta la superficie con color claro: el ruido de compresión es extenso pero apagado.
    let area = chroma.iter().filter(|&&c| c > DETAIL_CHROMA).count() as f32 / pixels.len() as f32;
    let presence = ((vivid - DETAIL_CHROMA) / 0.04).clamp(0.0, 1.0) * (area / DETAIL_AREA).min(1.0);
    (vivid, presence)
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fill(l: f32, c: f32, h: f32, n: usize) -> Vec<Lch> {
        vec![Lch::new(l, c, h); n]
    }

    #[test]
    fn finds_background_and_detail() {
        let mut pixels = fill(0.35, 0.06, 260.0, 900);
        pixels.extend(fill(0.7, 0.18, 50.0, 100));
        let source = analyze(&pixels);
        assert!(hue_delta(source.base.h, 260.0).abs() < 3.0);
        assert!(source.hues.iter().any(|h| hue_delta(h.h, 50.0).abs() < 3.0));
    }

    #[test]
    fn peak_across_zero() {
        let mut pixels = fill(0.6, 0.15, 356.0, 100);
        pixels.extend(fill(0.6, 0.15, 4.0, 100));
        assert!(hue_delta(analyze(&pixels).base.h, 0.0).abs() < 6.0);
    }

    #[test]
    fn grayscale_has_no_hues() {
        let source = analyze(&fill(0.5, 0.0, 0.0, 100));
        assert!(source.hues.is_empty());
        assert!(source.colorfulness < 0.001);
    }
}
