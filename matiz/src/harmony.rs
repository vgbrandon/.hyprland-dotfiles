use std::fmt;

use crate::color::hue_delta;

/// Plantillas de armonía de Matsuda, ajustadas a la imagen como en Cohen-Or et al. (2006).
/// Falta la N (sin color): es el caso sin plantilla.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum Template {
    SmallI,
    V,
    L,
    I,
    T,
    Y,
    X,
}

/// Zona de la rueda: centro y semiancho en grados.
type Sector = (f32, f32);

#[derive(Clone, Copy, Debug)]
pub struct Harmony {
    pub template: Template,
    pub rotation: f32,
}

/// Grados de desvío medio que se aceptan por cada grado de plantilla ahorrado:
/// sin esto ganarían siempre las anchas, que lo abarcan casi todo.
const WIDTH_COST: f32 = 0.06;

/// Tope del desvío: sin él, un resto ínfimo de color opuesto decidiría la plantilla por estar tan lejos.
const MAX_MISS: f32 = 45.0;

impl Template {
    pub const ALL: [Template; 7] =
        [Template::SmallI, Template::V, Template::L, Template::I, Template::T, Template::Y, Template::X];

    pub fn sectors(self) -> &'static [Sector] {
        match self {
            Template::SmallI => &[(0.0, 9.0)],
            Template::V => &[(0.0, 46.8)],
            Template::L => &[(0.0, 9.0), (90.0, 39.6)],
            Template::I => &[(0.0, 9.0), (180.0, 9.0)],
            Template::T => &[(0.0, 90.0)],
            Template::Y => &[(0.0, 46.8), (180.0, 9.0)],
            Template::X => &[(0.0, 46.8), (180.0, 46.8)],
        }
    }

    /// En i e I no caben tres acentos distintos; V y X son las mismas con las zonas ensanchadas.
    fn widened(self) -> Self {
        match self {
            Template::SmallI => Template::V,
            Template::I => Template::X,
            other => other,
        }
    }
}

impl fmt::Display for Template {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        f.write_str(match self {
            Template::SmallI => "i",
            Template::V => "V",
            Template::L => "L",
            Template::I => "I",
            Template::T => "T",
            Template::Y => "Y",
            Template::X => "X",
        })
    }
}

impl Harmony {
    /// Plantilla que mejor explica los tonos de la imagen, entre las que contienen `accent`.
    pub fn fit(histogram: &[f32; 360], accent: f32) -> Option<Self> {
        Self::rank(histogram, accent).into_iter().min_by(|a, b| a.0.total_cmp(&b.0)).map(|(_, harmony)| harmony)
    }

    /// El mejor giro de cada plantilla y su coste; vacío si la imagen no tiene color.
    pub fn rank(histogram: &[f32; 360], accent: f32) -> Vec<(f32, Self)> {
        let total: f32 = histogram.iter().sum();
        if total <= 0.0 {
            return Vec::new();
        }
        let best_rotation = |template: Template| {
            let mut best: Option<(f32, Harmony)> = None;
            let width: f32 = template.sectors().iter().map(|s| s.1 * 2.0).sum();
            for rotation in 0..360 {
                let harmony = Harmony { template, rotation: rotation as f32 };
                if harmony.shift(accent) != 0.0 {
                    continue;
                }
                let miss: f32 = histogram.iter().enumerate().map(|(h, w)| w * harmony.shift(h as f32).abs().min(MAX_MISS)).sum();
                let cost = miss / total + width * WIDTH_COST;
                if best.is_none_or(|(c, _)| cost < c) {
                    best = Some((cost, harmony));
                }
            }
            best
        };
        Template::ALL.into_iter().filter_map(best_rotation).collect()
    }

    /// La misma armonía con sitio para tres acentos.
    pub fn widened(self) -> Self {
        Harmony { template: self.template.widened(), ..self }
    }

    /// Giro que lleva `h` a la zona más cercana; 0 si ya está dentro.
    pub fn shift(&self, h: f32) -> f32 {
        self.template
            .sectors()
            .iter()
            .map(|(center, half)| {
                let to_center = hue_delta(h, center + self.rotation);
                to_center.signum() * (to_center.abs() - half).max(0.0)
            })
            .min_by(|a, b| a.abs().total_cmp(&b.abs()))
            .unwrap_or(0.0)
    }

    /// Tono de la plantilla más alejado de los ya elegidos.
    pub fn farthest(&self, picked: &[f32]) -> f32 {
        let apart = |h: f32| picked.iter().map(|p| hue_delta(*p, h).abs()).fold(360.0, f32::min);
        (0..360)
            .map(|h| h as f32)
            .filter(|h| self.shift(*h) == 0.0)
            .max_by(|a, b| apart(*a).total_cmp(&apart(*b)))
            .unwrap_or(0.0)
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fit(hues: &[(usize, f32)]) -> Harmony {
        let mut histogram = [0.0; 360];
        for (h, w) in hues {
            histogram[*h] = *w;
        }
        Harmony::fit(&histogram, hues[0].0 as f32).unwrap()
    }

    #[test]
    fn picks_the_simplest_template_that_fits() {
        assert_eq!(fit(&[(200, 1.0)]).template, Template::SmallI);
        assert_eq!(fit(&[(30, 1.0), (210, 1.0)]).template, Template::I);
        assert_eq!(fit(&[(330, 1.0), (0, 1.0), (50, 1.0)]).template, Template::V);
        assert_eq!(fit(&[(0, 1.0), (40, 1.0), (70, 1.0), (215, 1.0)]).template, Template::Y);
    }

    #[test]
    fn accent_is_always_inside() {
        // Un detalle mínimo no puede quedarse fuera de su propia armonía.
        let harmony = fit(&[(25, 0.01), (200, 1.0), (215, 1.0)]);
        assert_eq!(harmony.shift(25.0), 0.0);
    }

    #[test]
    fn ignores_traces_of_the_opposite_hue() {
        assert_eq!(fit(&[(20, 0.985), (200, 0.015)]).template, Template::SmallI);
    }

    #[test]
    fn gray_has_no_harmony() {
        assert!(Harmony::fit(&[0.0; 360], 0.0).is_none());
    }

    #[test]
    fn three_accents_fit_in_every_template() {
        for template in Template::ALL {
            let harmony = Harmony { template, rotation: 0.0 }.widened();
            for h in (0..360).map(|h| h as f32).filter(|h| harmony.shift(*h) == 0.0) {
                let second = harmony.farthest(&[h]);
                let third = harmony.farthest(&[h, second]);
                for (a, b) in [(h, second), (h, third), (second, third)] {
                    assert!(hue_delta(a, b).abs() >= 30.0, "{template}: {h} {second} {third}");
                }
            }
        }
    }
}
