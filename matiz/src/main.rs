mod color;
mod explain;
mod extract;
mod harmony;
mod scheme;
mod template;

use std::path::{Path, PathBuf};
use std::process::ExitCode;

use clap::{Parser, Subcommand};

use color::Rgb;
use scheme::Scheme;

/// Genera el tema del escritorio a partir de una imagen.
#[derive(Parser)]
#[command(version)]
struct Cli {
    #[command(subcommand)]
    command: Command,
}

#[derive(Subcommand)]
enum Command {
    /// Muestra la paleta de una imagen sin aplicar nada.
    Show {
        image: PathBuf,
        /// Salida en JSON para otros programas.
        #[arg(long)]
        json: bool,
    },
    /// Cuenta en JSON cómo se llega a la paleta; lo usa el informe gráfico.
    Explain { image: PathBuf },
    /// Guarda la paleta de una imagen y rellena las plantillas.
    Apply { image: PathBuf },
}

fn main() -> ExitCode {
    let result = match Cli::parse().command {
        Command::Show { image, json } => scheme_of(&image).map(|scheme| {
            if json {
                println!("{}", serde_json::to_string_pretty(&scheme).expect("la paleta siempre es JSON válido"));
            } else {
                print_swatches(&scheme);
            }
        }),
        Command::Explain { image } => source_of(&image).map(|source| println!("{}", explain::explain(&source))),
        Command::Apply { image } => scheme_of(&image).and_then(|scheme| {
            let errors = template::apply(&scheme);
            if errors.is_empty() { Ok(()) } else { Err(errors.join("\nmatiz: ")) }
        }),
    };
    match result {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("matiz: {error}");
            ExitCode::FAILURE
        }
    }
}

fn scheme_of(image: &Path) -> Result<Scheme, String> {
    source_of(image).map(|source| Scheme::dark(&source))
}

fn source_of(image: &Path) -> Result<extract::Source, String> {
    let pixels = extract::load(image).map_err(|e| format!("no se pudo leer {}: {e}", image.display()))?;
    Ok(extract::analyze(&pixels))
}

fn print_swatches(s: &Scheme) {
    let row = |name: &str, colors: &[Rgb]| {
        print!("{name:>12} ");
        for c in colors {
            print!(" \x1b[48;2;{};{};{}m      \x1b[0m {c}", c.0, c.1, c.2);
        }
        println!();
    };
    match s.harmony {
        Some(template) => println!("{:>12}  plantilla {template} de Matsuda", "armonía"),
        None => println!("{:>12}  sin color", "armonía"),
    }
    row("fondo", &[s.sunken, s.background, s.surface, s.surface_high, s.border]);
    row("texto", &[s.text, s.text_dim, s.comment, s.text_faint]);
    row("acentos", &[s.accent, s.secondary, s.tertiary, s.accent_dim]);
    row("significado", &[s.red, s.orange, s.yellow, s.green, s.cyan, s.blue, s.magenta]);
    row("terminal", &s.ansi[..8]);
    row("", &s.ansi[8..]);
}
