// SPDX-License-Identifier: MIT
//! CLI for the schema 9 inventory.
use crate::{cache::Cache, macho::Image, symbols, unified};
use std::{
    ffi::OsString,
    fs,
    io::{self, Write},
    os::unix::ffi::{OsStrExt, OsStringExt},
    path::PathBuf,
    process,
};

const USAGE: &str = "usage: objc-list [-h] --image IMAGE [--class CLASS_NAME]\n\
                     \x20                 [--symbol-image SYMBOL_IMAGE]\n\
                     \x20                 cache";
const IMAGE: &str = "--image";
const FLAGS: &[&str] = &["--help", IMAGE, "--class", "--symbol-image"];

/// An image option selects the unified CLI even if the cache name is a command.
pub fn has_image_option(args: &[OsString]) -> bool {
    args.iter().take_while(|arg| *arg != "--").any(|arg| {
        let flag = arg.as_bytes().split(|&byte| byte == b'=').next().unwrap();
        flag.len() > 2 && flag.starts_with(b"--") && IMAGE.as_bytes().starts_with(flag)
    })
}

fn help() {
    println!(
        "{USAGE}\n\nStream a cache-aware Objective-C inventory as JSON Lines.\n\n\
         positional arguments:\n  cache                 main dyld cache\n\n\
         options:\n  -h, --help            show this help message and exit\n\
         \x20 --image IMAGE         rebased extracted Mach-O\n\
         \x20 --class CLASS_NAME    limit to one class and its protocol graph\n\
         \x20 --symbol-image SYMBOL_IMAGE\n\
         \x20                       additional rebased Mach-O for external class symbols\n\
         \x20                       (repeatable)"
    );
}

fn option_like(arg: &OsString) -> bool {
    let bytes = arg.as_bytes();
    bytes.len() > 1
        && bytes[0] == b'-'
        && !bytes.contains(&b' ')
        && !arg.to_str().is_some_and(|text| {
            let number = &text[1..];
            let digits = |part: &str| part.bytes().all(|byte| byte.is_ascii_digit());
            number.split_once('.').map_or_else(
                || digits(number),
                |(whole, fraction)| digits(whole) && !fraction.is_empty() && digits(fraction),
            )
        })
}

#[derive(Default)]
struct Options {
    cache: Option<PathBuf>,
    image: Option<PathBuf>,
    class: Option<String>,
    symbol_images: Vec<PathBuf>,
}

fn parse(args: Vec<OsString>, implicit_cache: Option<PathBuf>) -> Result<Options, String> {
    let mut options = Options::default();
    let mut args = args.into_iter().peekable();
    let mut positional = false;
    let mut extras = Vec::new();
    while let Some(arg) = args.next() {
        if !positional && arg == "--" {
            positional = true;
            if options.cache.is_some() {
                extras.push("--".to_owned());
            }
            continue;
        }
        if !positional && (arg == "--help" || arg == "-h") {
            help();
            process::exit(0);
        }
        if !positional && option_like(&arg) {
            let bytes = arg.as_bytes();
            let (flag, inline) = bytes
                .iter()
                .position(|&byte| byte == b'=')
                .map_or((bytes, None), |split| {
                    (&bytes[..split], Some(&bytes[split + 1..]))
                });
            let flag = std::str::from_utf8(flag).unwrap_or("");
            let matching: Vec<_> = FLAGS
                .iter()
                .copied()
                .filter(|candidate| flag.starts_with("--") && candidate.starts_with(flag))
                .collect();
            let flag = match matching.as_slice() {
                [flag] => *flag,
                [] => {
                    extras.push(crate::json_text::decode(arg.as_bytes()));
                    continue;
                }
                _ => {
                    return Err(format!(
                        "ambiguous option: {} could match {}",
                        arg.to_string_lossy(),
                        matching.join(", ")
                    ))
                }
            };
            let mut value = || {
                inline
                    .map(|bytes| OsString::from_vec(bytes.to_vec()))
                    .or_else(|| args.next_if(|next| !option_like(next)))
                    .ok_or_else(|| format!("argument {flag}: expected one argument"))
            };
            match flag {
                IMAGE => options.image = Some(value()?.into()),
                "--symbol-image" => options.symbol_images.push(value()?.into()),
                "--class" => options.class = Some(crate::json_text::decode(value()?.as_bytes())),
                "--help" => {
                    if let Some(inline) = inline {
                        return Err(format!(
                            "argument -h/--help: ignored explicit argument '{}'",
                            String::from_utf8_lossy(inline)
                        ));
                    }
                    help();
                    process::exit(0);
                }
                _ => unreachable!(),
            }
        } else if options.cache.is_none() {
            options.cache = Some(arg.into());
        } else {
            extras.push(crate::json_text::decode(arg.as_bytes()));
        }
    }
    // A positional cache after `unified` makes it an explicit subcommand.
    // With just an image option, the leading `unified` is the cache filename.
    if options.image.is_some() && options.cache.is_none() {
        options.cache = implicit_cache;
    }
    if options.cache.is_none() || options.image.is_none() {
        let required = match (options.cache.is_none(), options.image.is_none()) {
            (true, true) => "cache, --image",
            (true, false) => "cache",
            _ => "--image",
        };
        return Err(format!("the following arguments are required: {required}"));
    }
    if !extras.is_empty() {
        return Err(format!("unrecognized arguments: {}", extras.join(" ")));
    }
    Ok(options)
}

fn inventory(options: Options, out: &mut impl Write) -> Result<u64, String> {
    let path = options.image.unwrap();
    let data = fs::read(&path).map_err(|error| crate::cache::path_error(&path, error))?;
    let image = Image::new(&data)?;
    let mut symbols = (!options.symbol_images.is_empty()).then(symbols::ClassSymbols::new);
    if let Some(symbols) = &mut symbols {
        symbols::extend_class_symbols(&data, symbols)?;
        for path in options.symbol_images {
            let data = fs::read(&path).map_err(|error| crate::cache::path_error(&path, error))?;
            Image::new(&data)?;
            symbols::extend_class_symbols(&data, symbols)?;
        }
    }
    let cache = Cache::open(&options.cache.unwrap())?;
    unified::emit_inventory(
        &image,
        &cache,
        out,
        options.class.as_deref(),
        symbols.as_ref(),
    )
}

pub fn run(args: Vec<OsString>, implicit_cache: Option<PathBuf>) {
    let options = match parse(args, implicit_cache) {
        Ok(options) => options,
        Err(error) => {
            eprintln!(
                "{USAGE}\nobjc-list: error: {}",
                crate::json_text::diagnostic(&error)
            );
            process::exit(2);
        }
    };
    let mut out = io::BufWriter::new(io::stdout().lock());
    let result = inventory(options, &mut out);
    let flushed = out.flush().map_err(|error| error.to_string());
    match result.and_then(|errors| flushed.map(|()| errors)) {
        Ok(0) => {}
        Ok(_) => process::exit(1),
        Err(error) => {
            eprintln!("error: {}", crate::json_text::diagnostic(&error));
            process::exit(1);
        }
    }
}
