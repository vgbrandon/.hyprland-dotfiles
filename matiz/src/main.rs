mod color;
mod extract;
mod harmony;
mod scheme;

use std::path::PathBuf;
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
}

fn main() -> ExitCode {
    let Command::Show { image, json } = Cli::parse().command;
    let pixels = match extract::load(&image) {
        Ok(pixels) => pixels,
        Err(error) => {
            eprintln!("matiz: no se pudo leer {}: {error}", image.display());
            return ExitCode::FAILURE;
        }
    };
    let scheme = Scheme::dark(&extract::analyze(&pixels));
    if json {
        println!("{}", serde_json::to_string_pretty(&scheme).expect("la paleta siempre es JSON válido"));
    } else {
        print_swatches(&scheme);
    }
    ExitCode::SUCCESS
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
    row("texto", &[s.text, s.text_dim, s.text_faint]);
    row("acentos", &[s.accent, s.secondary, s.tertiary, s.accent_dim]);
    row("significado", &[s.red, s.orange, s.yellow, s.green, s.cyan, s.blue, s.magenta]);
    row("terminal", &s.ansi[..8]);
    row("", &s.ansi[8..]);
}
