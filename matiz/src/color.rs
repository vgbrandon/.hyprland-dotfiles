use std::fmt;

#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub struct Rgb(pub u8, pub u8, pub u8);

/// OKLCH: a igual `l`, todos los tonos se perciben igual de claros (en HSL no).
#[derive(Clone, Copy, Debug, PartialEq)]
pub struct Lch {
    pub l: f32,
    pub c: f32,
    /// Grados, 0..360.
    pub h: f32,
}

impl fmt::Display for Rgb {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        write!(f, "#{:02x}{:02x}{:02x}", self.0, self.1, self.2)
    }
}

fn to_linear(v: u8) -> f32 {
    let v = v as f32 / 255.0;
    if v <= 0.04045 { v / 12.92 } else { ((v + 0.055) / 1.055).powf(2.4) }
}

fn from_linear(v: f32) -> u8 {
    let v = v.clamp(0.0, 1.0);
    let v = if v <= 0.0031308 { v * 12.92 } else { 1.055 * v.powf(1.0 / 2.4) - 0.055 };
    (v * 255.0).round() as u8
}

impl Rgb {
    /// Luminancia de APCA, que tiene en cuenta la luz que refleja la pantalla en los negros.
    fn luminance(self) -> f32 {
        let [r, g, b] = [self.0, self.1, self.2].map(|v| (v as f32 / 255.0).powf(2.4));
        let y = 0.2126729 * r + 0.7151522 * g + 0.072175 * b;
        if y < 0.022 { y + (0.022 - y).powf(1.414) } else { y }
    }

    /// Contraste APCA (0.0.98G-4g) de este color como texto sobre `background`, de 0 a 108 sin signo.
    /// WCAG 2 exagera el contraste entre colores oscuros.
    pub fn contrast(self, background: Rgb) -> f32 {
        let (text, back) = (self.luminance(), background.luminance());
        let contrast = if back > text {
            (back.powf(0.56) - text.powf(0.57)) * 1.14
        } else {
            (text.powf(0.62) - back.powf(0.65)) * 1.14
        };
        if contrast < 0.1 { 0.0 } else { (contrast - 0.027) * 100.0 }
    }

    /// Interpola en OKLab: en sRGB los colores intermedios salen más oscuros.
    pub fn mix(self, to: Rgb, t: f32) -> Rgb {
        self.to_lch().mix(to.to_lch(), t).to_rgb()
    }

    /// Diferencia percibida; por debajo de 0,05 cuesta distinguirlos en texto.
    pub fn distance(self, other: Rgb) -> f32 {
        let (x, y) = (self.to_lch(), other.to_lch());
        let ((a1, b1), (a2, b2)) = (x.ab(), y.ab());
        (x.l - y.l).hypot(a1 - a2).hypot(b1 - b2)
    }

    pub fn to_lch(self) -> Lch {
        let (r, g, b) = (to_linear(self.0), to_linear(self.1), to_linear(self.2));
        let l = (0.41222147 * r + 0.53633254 * g + 0.051445995 * b).cbrt();
        let m = (0.2119035 * r + 0.6806995 * g + 0.10739696 * b).cbrt();
        let s = (0.08830246 * r + 0.28171884 * g + 0.6299787 * b).cbrt();
        let a = 1.9779985 * l - 2.4285922 * m + 0.4505937 * s;
        let b = 0.025904037 * l + 0.78277177 * m - 0.80867577 * s;
        Lch {
            l: 0.21045426 * l + 0.7936178 * m - 0.004072047 * s,
            c: a.hypot(b),
            h: b.atan2(a).to_degrees().rem_euclid(360.0),
        }
    }
}

impl Lch {
    pub fn new(l: f32, c: f32, h: f32) -> Self {
        Lch { l, c, h: h.rem_euclid(360.0) }
    }

    fn ab(self) -> (f32, f32) {
        let (sin, cos) = self.h.to_radians().sin_cos();
        (self.c * cos, self.c * sin)
    }

    pub fn mix(self, to: Lch, t: f32) -> Lch {
        let ((a1, b1), (a2, b2)) = (self.ab(), to.ab());
        let (a, b) = (a1 + (a2 - a1) * t, b1 + (b2 - b1) * t);
        Lch::new(self.l + (to.l - self.l) * t, a.hypot(b), b.atan2(a).to_degrees())
    }

    fn to_linear_rgb(self) -> [f32; 3] {
        let (a, b) = self.ab();
        let l = (self.l + 0.39633778 * a + 0.21580376 * b).powi(3);
        let m = (self.l - 0.105561346 * a - 0.06385417 * b).powi(3);
        let s = (self.l - 0.08948418 * a - 1.2914855 * b).powi(3);
        [
            4.0767417 * l - 3.3077116 * m + 0.23096993 * s,
            -1.268438 * l + 2.6097574 * m - 0.34131938 * s,
            -0.0041960863 * l - 0.7034186 * m + 1.7076147 * s,
        ]
    }

    fn in_gamut(self) -> bool {
        self.to_linear_rgb().iter().all(|v| (-0.0005..=1.0005).contains(v))
    }

    /// Si el color no cabe en sRGB se baja el croma: recortar los canales cambiaría el tono.
    pub fn to_rgb(self) -> Rgb {
        let mut color = self;
        if !color.in_gamut() {
            let (mut low, mut high) = (0.0, self.c);
            for _ in 0..16 {
                color.c = (low + high) / 2.0;
                if color.in_gamut() { low = color.c } else { high = color.c }
            }
            color.c = low;
        }
        let [r, g, b] = color.to_linear_rgb();
        Rgb(from_linear(r), from_linear(g), from_linear(b))
    }

    /// Aclara lo justo para alcanzar `contrast` sobre `background`.
    pub fn lighten_to_contrast(mut self, background: Rgb, contrast: f32) -> Self {
        while self.to_rgb().contrast(background) < contrast && self.l < 1.0 {
            self.l = (self.l + 0.005).min(1.0);
        }
        self
    }
}

/// Claridad a la que un tono alcanza su máximo croma en sRGB: alta en el amarillo, baja en el rojo y el azul.
pub fn purest_lightness(h: f32) -> f32 {
    (30..100)
        .map(|l| Lch::new(l as f32 / 100.0, 0.4, h).to_rgb().to_lch())
        .max_by(|a, b| a.c.total_cmp(&b.c))
        .map_or(0.7, |purest| purest.l)
}

/// Camino más corto de `from` a `to` en la rueda de color, de -180 a 180.
pub fn hue_delta(from: f32, to: f32) -> f32 {
    (to - from + 180.0).rem_euclid(360.0) - 180.0
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn roundtrip() {
        for rgb in [Rgb(0, 0, 0), Rgb(255, 255, 255), Rgb(122, 162, 247), Rgb(255, 0, 0), Rgb(0, 255, 0), Rgb(1, 2, 200)] {
            let back = rgb.to_lch().to_rgb();
            for (a, b) in [(rgb.0, back.0), (rgb.1, back.1), (rgb.2, back.2)] {
                assert!(a.abs_diff(b) <= 1, "{rgb} -> {back}");
            }
        }
    }

    #[test]
    fn gamut_mapping_keeps_hue() {
        for h in (0..360).step_by(15) {
            let mapped = Lch::new(0.75, 0.4, h as f32).to_rgb().to_lch();
            assert!(hue_delta(h as f32, mapped.h).abs() < 2.0, "{h} -> {}", mapped.h);
        }
    }

    #[test]
    fn mix_ends_match() {
        let (a, b) = (Rgb(9, 29, 28), Rgb(122, 162, 247));
        assert_eq!((a.mix(b, 0.0), a.mix(b, 1.0)), (a, b));
    }

    #[test]
    fn known_contrast() {
        let (black, white, gray) = (Rgb(0, 0, 0), Rgb(255, 255, 255), Rgb(136, 136, 136));
        for (text, background, expected) in
            [(black, white, 106.0), (white, black, 107.9), (gray, white, 63.1), (white, gray, 68.5)]
        {
            let contrast = text.contrast(background);
            assert!((contrast - expected).abs() < 0.1, "{text} sobre {background}: {contrast}");
        }
    }

    #[test]
    fn hue_wraps() {
        assert_eq!(hue_delta(350.0, 10.0), 20.0);
        assert_eq!(hue_delta(10.0, 350.0), -20.0);
    }
}
