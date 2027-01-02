use serde_json::{Value, json};

use crate::color::{Lch, Rgb};
use crate::extract::{Hue, Source};
use crate::harmony::Harmony;
use crate::scheme::{SEMANTIC, SEMANTIC_NAMES, Scheme, TARGETS};

/// Los pasos intermedios que llevan de la imagen a la paleta.
pub fn explain(source: &Source) -> Value {
    let (scheme, trace) = Scheme::explained(source);
    let vivid = |h: f32| Lch::new(0.72, 0.14, h).to_rgb();
    let hue = |hue: &Hue| {
        json!({ "h": hue.h, "c": hue.c, "weight": hue.weight, "presence": hue.presence, "color": vivid(hue.h) })
    };

    let first = trace.accents.hues[0].h;
    let templates: Vec<Value> = Harmony::rank(&source.histogram, first)
        .iter()
        .map(|(cost, harmony)| {
            json!({
                "name": harmony.template.to_string(),
                "cost": cost,
                "rotation": harmony.rotation,
                "sectors": harmony.template.sectors(),
                "chosen": trace.accents.harmony.is_some_and(|h| h.template == harmony.template),
            })
        })
        .collect();
    let used = trace.accents.harmony.map(Harmony::widened);

    let accents: Vec<Value> = ["accent", "secondary", "tertiary"]
        .into_iter()
        .zip([scheme.accent, scheme.secondary, scheme.tertiary])
        .enumerate()
        .map(|(i, (role, color))| {
            let origin = trace.accents.origins[i];
            json!({
                "role": role,
                "color": color,
                "h": trace.accents.hues[i].h,
                "origin": origin,
                "origin_color": origin.map(vivid),
            })
        })
        .collect();

    let finals = [
        scheme.red, scheme.orange, scheme.yellow, scheme.green, scheme.cyan, scheme.blue, scheme.magenta,
    ];
    let semantic: Vec<Value> = (0..7)
        .map(|i| {
            json!({
                "name": SEMANTIC_NAMES[i],
                "ideal": vivid(SEMANTIC[i].0),
                "own": trace.semantic[i].map(|h| vivid(h.h)),
                "color": finals[i],
            })
        })
        .collect();

    let contrast = |role: &str, color: Rgb, target: f32| {
        json!({ "role": role, "color": color, "target": target, "value": color.contrast(scheme.background) })
    };
    let [text, dim, comment, faint, accent, code] = TARGETS;
    let weakest = scheme
        .code
        .into_iter()
        .min_by(|a, b| a.contrast(scheme.background).total_cmp(&b.contrast(scheme.background)))
        .expect("siempre hay cinco colores de código");

    let lightness = |role: &str, color: Rgb| {
        let lch = color.to_lch();
        json!({ "role": role, "color": color, "l": lch.l, "c": lch.c })
    };

    json!({
        "colorfulness": source.colorfulness,
        "color": trace.color,
        "wheel": (0..360).map(|h| vivid(h as f32)).collect::<Vec<_>>(),
        "surface": source.surface.to_vec(),
        "vivid": source.histogram.to_vec(),
        "base": hue(&source.base),
        "hues": source.hues.iter().map(hue).collect::<Vec<_>>(),
        "templates": templates,
        "used": used.map(|h| json!({
            "name": h.template.to_string(), "rotation": h.rotation, "sectors": h.template.sectors(),
        })),
        "accents": accents,
        "semantic": semantic,
        "error": {
            "before": trace.red,
            "after": scheme.red,
            "distance_before": trace.red.distance(scheme.accent),
            "distance": scheme.red.distance(scheme.accent),
        },
        "contrast": [
            contrast("text", scheme.text, text),
            contrast("code", weakest, code),
            contrast("text_dim", scheme.text_dim, dim),
            contrast("accent", scheme.accent, accent),
            contrast("comment", scheme.comment, comment),
            contrast("text_faint", scheme.text_faint, faint),
        ],
        "tones": [
            lightness("sunken", scheme.sunken),
            lightness("background", scheme.background),
            lightness("surface", scheme.surface),
            lightness("surface_high", scheme.surface_high),
            lightness("border", scheme.border),
            lightness("text_faint", scheme.text_faint),
            lightness("comment", scheme.comment),
            lightness("text_dim", scheme.text_dim),
            lightness("text", scheme.text),
            lightness("accent", scheme.accent),
            lightness("secondary", scheme.secondary),
            lightness("tertiary", scheme.tertiary),
        ],
        "code_from": trace.code,
        "scheme": scheme,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::extract::analyze;

    #[test]
    fn explains_color_and_gray() {
        let color = explain(&analyze(&vec![Lch::new(0.6, 0.15, 30.0); 100]));
        assert_eq!(color["templates"].as_array().unwrap().iter().filter(|t| t["chosen"] == true).count(), 1);
        assert_eq!(color["code_from"].as_array().unwrap().len(), 5);

        let gray = explain(&analyze(&vec![Lch::new(0.5, 0.0, 0.0); 100]));
        assert!(gray["used"].is_null());
        assert_eq!(gray["code_from"].as_array().unwrap().len(), 5);
    }
}
