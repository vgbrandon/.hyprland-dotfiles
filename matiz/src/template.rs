use std::path::{Path, PathBuf};
use std::{env, fs, io};

use serde::Deserialize;

use crate::color::Rgb;
use crate::scheme::Scheme;

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Config {
    #[serde(default)]
    template: Vec<Template>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Template {
    /// Relativa a la carpeta de configuración.
    input: PathBuf,
    output: PathBuf,
}

fn xdg(variable: &str, fallback: &str) -> PathBuf {
    env::var_os(variable)
        .map(PathBuf::from)
        .filter(|p| p.is_absolute())
        .unwrap_or_else(|| home().join(fallback))
        .join("matiz")
}

fn home() -> PathBuf {
    env::home_dir().unwrap_or_default()
}

fn expand(path: &Path) -> PathBuf {
    path.strip_prefix("~").map_or_else(|_| path.to_path_buf(), |rest| home().join(rest))
}

/// Guarda la paleta y rellena las plantillas. Una plantilla rota no impide las demás: devuelve los fallos.
pub fn apply(scheme: &Scheme) -> Vec<String> {
    let mut errors = Vec::new();
    let palette = serde_json::to_string_pretty(scheme).expect("la paleta siempre es JSON válido");
    let path = xdg("XDG_STATE_HOME", ".local/state").join("palette.json");
    if let Err(error) = write(&path, &palette) {
        errors.push(format!("{}: {error}", path.display()));
    }

    let dir = xdg("XDG_CONFIG_HOME", ".config");
    let config = match load(&dir.join("config.toml")) {
        Ok(config) => config,
        Err(error) => {
            errors.push(format!("config.toml: {error}"));
            return errors;
        }
    };
    for template in config.template {
        let result = fs::read_to_string(dir.join(&template.input))
            .map_err(|e| e.to_string())
            .and_then(|text| render(&text, scheme))
            .and_then(|text| write(&expand(&template.output), &text).map_err(|e| e.to_string()));
        if let Err(error) = result {
            errors.push(format!("{}: {error}", template.input.display()));
        }
    }
    errors
}

fn load(path: &Path) -> Result<Config, String> {
    match fs::read_to_string(path) {
        Ok(text) => toml::from_str(&text).map_err(|e| e.to_string()),
        Err(error) if error.kind() == io::ErrorKind::NotFound => Ok(Config { template: Vec::new() }),
        Err(error) => Err(error.to_string()),
    }
}

/// Con renombrado: los programas que vigilan el archivo nunca lo ven a medias.
fn write(path: &Path, text: &str) -> io::Result<()> {
    if let Some(dir) = path.parent() {
        fs::create_dir_all(dir)?;
    }
    let mut temporary = path.as_os_str().to_owned();
    temporary.push(".new");
    fs::write(&temporary, text)?;
    fs::rename(&temporary, path)
}

/// `{{ accent }}` es el color y `{{ accent 20% }}`, el color con esa opacidad.
fn render(text: &str, scheme: &Scheme) -> Result<String, String> {
    let mut out = String::with_capacity(text.len());
    let mut rest = text;
    while let Some(start) = rest.find("{{") {
        let line = text[..text.len() - rest.len() + start].matches('\n').count() + 1;
        let end = rest[start..].find("}}").ok_or(format!("línea {line}: falta cerrar }}}}"))? + start;
        out.push_str(&rest[..start]);
        let value = value(&rest[start + 2..end], scheme).map_err(|e| format!("línea {line}: {e}"))?;
        out.push_str(&value);
        rest = &rest[end + 2..];
    }
    out.push_str(rest);
    Ok(out)
}

fn value(expression: &str, scheme: &Scheme) -> Result<String, String> {
    let mut words = expression.split_whitespace();
    let name = words.next().ok_or("expresión vacía")?;
    let color = role(name, scheme).ok_or(format!("no existe el color «{name}»"))?;
    let opacity = match words.next() {
        None => return Ok(color.to_string()),
        Some(word) => word
            .strip_suffix('%')
            .and_then(|n| n.parse::<u8>().ok())
            .filter(|n| *n <= 100)
            .ok_or(format!("opacidad no válida «{word}»"))?,
    };
    match words.next() {
        Some(extra) => Err(format!("sobra «{extra}»")),
        None => Ok(format!("{color}{:02x}", (opacity as f32 * 2.55).round() as u8)),
    }
}

fn role(name: &str, s: &Scheme) -> Option<Rgb> {
    if let Some(index) = name.strip_prefix("ansi") {
        return s.ansi.get(index.parse::<usize>().ok()?).copied();
    }
    Some(match name {
        "background" => s.background,
        "sunken" => s.sunken,
        "surface" => s.surface,
        "surface_high" => s.surface_high,
        "border" => s.border,
        "text" => s.text,
        "text_dim" => s.text_dim,
        "text_faint" => s.text_faint,
        "accent" => s.accent,
        "accent_dim" => s.accent_dim,
        "on_accent" => s.on_accent,
        "secondary" => s.secondary,
        "tertiary" => s.tertiary,
        "red" => s.red,
        "orange" => s.orange,
        "yellow" => s.yellow,
        "green" => s.green,
        "cyan" => s.cyan,
        "blue" => s.blue,
        "magenta" => s.magenta,
        _ => return None,
    })
}

#[cfg(test)]
mod tests {
    use super::*;
    use crate::color::Lch;
    use crate::extract::analyze;

    fn scheme() -> Scheme {
        Scheme::dark(&analyze(&[Lch::new(0.6, 0.1, 260.0); 10]))
    }

    #[test]
    fn replaces_colors() {
        let s = scheme();
        let text = render("a={{ accent }} b={{red 20%}} c={{ ansi15 }};", &s).unwrap();
        assert_eq!(text, format!("a={} b={}33 c={};", s.accent, s.red, s.text));
    }

    #[test]
    fn every_role_of_the_palette_is_usable() {
        let s = scheme();
        let json = serde_json::to_value(&s).unwrap();
        for name in json.as_object().unwrap().keys().filter(|k| !["harmony", "ansi"].contains(&k.as_str())) {
            assert!(role(name, &s).is_some(), "{name}");
        }
    }

    #[test]
    fn reports_line_of_mistakes() {
        for text in ["\n{{ acento }}", "\n{{ red 120% }}", "\n{{ red", "\n{{ }}", "\n{{ red 10% x }}"] {
            assert!(render(text, &scheme()).unwrap_err().starts_with("línea 2"), "{text}");
        }
    }
}
