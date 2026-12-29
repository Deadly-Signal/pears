// SPDX-License-Identifier: MIT
//! Native cache-aware inventory and focused metadata inspection commands.
mod cache;
mod cache_literals;
mod categories;
mod collection_literals;
mod coverage;
mod data_literals;
mod duplicate_classes;
mod image_info;
mod images;
mod initializers;
mod inventory;
mod json_inventory;
mod json_text;
mod legacy_metadata;
mod literal_audit;
mod literal_value;
mod macho;
mod methods;
mod number_literals;
mod objc_audit;
mod objc_salvage;
mod objc_swift_metadata;
mod objc_references;
mod optimization;
mod properties;
mod protocols;
mod runtime_sections;
mod scoffs;
mod stub_survey;
mod swift_context;
mod swift_generic;
mod swift_stub;
mod swift_stubs;
mod swift_symbolic;
mod symbols;
mod type_encoding;
mod unified;
mod unified_cli;

use std::{
    env,
    ffi::OsStr,
    fs,
    io::{self, Write},
    process,
};

fn hex_address(value: &OsStr) -> Result<u64, String> {
    let text = value.to_str().ok_or("invalid address")?;
    u64::from_str_radix(text.strip_prefix("0x").unwrap_or(text), 16)
        .map_err(|error| error.to_string())
}

fn write_json(value: &serde_json::Value) -> Result<(), String> {
    let mut out = io::BufWriter::new(io::stdout().lock());
    json_text::write(&mut out, value).map_err(|error| error.to_string())?;
    out.flush().map_err(|error| error.to_string())
}

fn run() -> Result<(), String> {
    let mut args = env::args_os().skip(1).collect::<Vec<_>>().into_iter();
    let Some(command) = args.next() else {
        unified_cli::run(Vec::new(), None);
        return Ok(());
    };
    if command == "unified" {
        unified_cli::run(args.collect(), Some(command.into()));
        return Ok(());
    }
    if unified_cli::has_image_option(args.as_slice())
        || !matches!(
            command.to_str(),
            Some(
                "header-images"
                    | "objc-optimization"
                    | "objc-runtime-sections"
                    | "objc-scoffs"
                    | "image-info"
                    | "image-info-survey"
                    | "duplicate-classes"
                    | "legacy-metadata"
                    | "objc-coverage"
                    | "cache-literals"
                    | "literal-audit"
                    | "objc-pool-audit"
                    | "initializers"
                    | "initializer-survey"
                    | "swift-stub-survey"
                    | "pointer"
                    | "string"
                    | "methods"
                    | "methods-many"
                    | "categories"
                    | "swift-stubs"
                    | "swift-context"
                    | "swift-nominal"
                    | "swift-extension"
                    | "swift-anonymous"
                    | "swift-generic"
                    | "swift-symbolic"
                    | "swift-stub"
                    | "numbers"
                    | "collections"
                    | "references"
                    | "data-literals"
                    | "properties"
                    | "protocol-refs"
                    | "protocol-graph"
                    | "inventory"
                    | "inventory-json"
                    | "sections"
            )
        )
    {
        unified_cli::run(std::iter::once(command).chain(args).collect(), None);
        return Ok(());
    }
    let path = args
        .next()
        .ok_or("usage: objc-list sections <rebased-image>")?;
    if command == "cache-literals" {
        if args.next().is_some() {
            return Err("usage: objc-list cache-literals <cache>".into());
        }
        let cache = cache::Cache::open(path.as_ref())?;
        let mut output = io::BufWriter::new(io::stdout().lock());
        cache_literals::stream(&cache, &mut output)?;
        return output.flush().map_err(|error| error.to_string());
    }
    if command == "literal-audit" {
        if args.next().is_some() {
            return Err("usage: objc-list literal-audit <cache>".into());
        }
        return write_json(&literal_audit::survey(&cache::Cache::open(path.as_ref())?)?);
    }
    if command == "objc-pool-audit" {
        if args.next().is_some() {
            return Err("usage: objc-list objc-pool-audit <cache>".into());
        }
        return write_json(&objc_audit::survey(&cache::Cache::open(path.as_ref())?)?);
    }
    if command == "objc-coverage" {
        let deep = match args.next().as_deref() {
            None => false,
            Some(flag) if flag == "--semantic" && args.next().is_none() => true,
            _ => return Err("usage: objc-list objc-coverage <cache> [--semantic]".into()),
        };
        return write_json(&coverage::survey(
            &cache::Cache::open(path.as_ref())?,
            deep,
        )?);
    }
    if command == "legacy-metadata" {
        if args.next().is_some() {
            return Err("usage: objc-list legacy-metadata <rebased-image>".into());
        }
        let data = fs::read(&path).map_err(|error| cache::path_error(path.as_ref(), error))?;
        return write_json(&legacy_metadata::decode(&macho::Image::new(&data)?)?);
    }
    if command == "duplicate-classes" {
        if args.next().is_some() {
            return Err("usage: objc-list duplicate-classes <rebased-image>".into());
        }
        let data = fs::read(&path).map_err(|error| cache::path_error(path.as_ref(), error))?;
        return write_json(&duplicate_classes::decode(&macho::Image::new(&data)?)?);
    }
    if command == "image-info" || command == "image-info-survey" {
        if args.next().is_some() {
            return Err(
                "usage: objc-list image-info <rebased-image> | image-info-survey <cache>".into(),
            );
        }
        if command == "image-info-survey" {
            return write_json(&image_info::survey(&cache::Cache::open(path.as_ref())?)?);
        }
        let data = fs::read(&path).map_err(|error| cache::path_error(path.as_ref(), error))?;
        return write_json(&image_info::extracted(&macho::Image::new(&data)?)?);
    }
    if command == "objc-scoffs" {
        if args.next().is_some() {
            return Err("usage: objc-list objc-scoffs <rebased-libobjc>".into());
        }
        let data = fs::read(&path).map_err(|error| cache::path_error(path.as_ref(), error))?;
        return write_json(&scoffs::decode(&data)?);
    }
    if command == "objc-runtime-sections" {
        if args.next().is_some() {
            return Err("usage: objc-list objc-runtime-sections <cache>".into());
        }
        return write_json(&runtime_sections::decode(&cache::Cache::open(
            path.as_ref(),
        )?)?);
    }
    if command == "initializers" {
        if args.next().is_some() {
            return Err("usage: objc-list initializers <rebased-image>".into());
        }
        let data = fs::read(&path).map_err(|error| cache::path_error(path.as_ref(), error))?;
        return write_json(&initializers::extracted(&macho::Image::new(&data)?)?);
    }
    if command == "initializer-survey" {
        let image = args.next();
        if args.next().is_some() {
            return Err("usage: objc-list initializer-survey <cache> [install-name]".into());
        }
        let image = image
            .as_deref()
            .map(|name| name.to_str().ok_or("invalid install name"))
            .transpose()?;
        let cache = cache::Cache::open(path.as_ref())?;
        return write_json(&initializers::survey(&cache, image)?);
    }
    if command == "objc-optimization" {
        let selection = args.next();
        let name = selection.as_deref().and_then(OsStr::to_str);
        if args.next().is_some()
            || selection.is_some() && !matches!(name, Some("selector" | "class" | "protocol"))
        {
            return Err(
                "usage: objc-list objc-optimization <cache> [selector|class|protocol]".into(),
            );
        }
        let cache = cache::Cache::open(path.as_ref())?;
        let mut out = io::BufWriter::new(io::stdout().lock());
        optimization::stream(&cache, name, &mut out)?;
        return out.flush().map_err(|error| error.to_string());
    }
    if command == "header-images" {
        if args.next().is_some() {
            return Err("usage: objc-list header-images <cache>".into());
        }
        let cache = cache::Cache::open(path.as_ref())?;
        return write_json(&images::header_images(&cache)?);
    }
    if command == "swift-stub-survey" {
        if args.next().is_some() {
            return Err("usage: objc-list swift-stub-survey <cache>".into());
        }
        let cache = cache::Cache::open(path.as_ref())?;
        let result = stub_survey::decode(&cache)?;
        write_json(&result)?;
        if result["errors"]
            .as_array()
            .is_some_and(|errors| !errors.is_empty())
        {
            process::exit(1);
        }
        return Ok(());
    }
    if command == "pointer" || command == "string" {
        let address = args
            .next()
            .ok_or("usage: objc-list pointer <cache> <hex-address>")?;
        if args.next().is_some() {
            return Err("too many arguments".into());
        }
        let address = hex_address(&address)?;
        let cache = cache::Cache::open(path.as_ref())?;
        if command == "pointer" {
            println!("{:#x}", cache.pointer(address)?);
        } else if let Some(bytes) = cache.string_bytes(address)? {
            for byte in bytes {
                print!("{byte:02x}");
            }
            println!();
        } else {
            println!("null");
        }
        return Ok(());
    }
    if command == "methods" || command == "methods-many" {
        let mut raw = false;
        let mut resolve_images = false;
        let mut pointers = Vec::new();
        for arg in args {
            match arg.to_str() {
                Some("--raw") => raw = true,
                Some("--resolve-images") => resolve_images = true,
                _ => pointers.push(hex_address(&arg)?),
            }
        }
        if pointers.is_empty() {
            return Err("at least one method-list pointer is required".into());
        }
        if command == "methods" && pointers.len() != 1 {
            return Err("methods accepts one pointer; use methods-many for a batch".into());
        }
        let cache = cache::Cache::open(path.as_ref())?;
        let image_table = if resolve_images {
            Some(images::header_images(&cache)?)
        } else {
            None
        };
        let result: Result<Vec<_>, String> = pointers
            .into_iter()
            .map(|pointer| {
                let mut result = methods::decode(&cache, pointer, !raw)?;
                if let Some(serde_json::Value::Array(table)) = &image_table {
                    images::annotate(&mut result["lists"], table)?;
                }
                Ok(result)
            })
            .collect();
        let mut result = result?;
        let output = if command == "methods" {
            result.remove(0)
        } else {
            serde_json::Value::Array(result)
        };
        return write_json(&output);
    }
    if command == "categories" || command == "swift-stubs" {
        let image = args
            .next()
            .ok_or("usage: objc-list categories <cache> <image>")?;
        let data = fs::read(image).map_err(|error| error.to_string())?;
        let image = macho::Image::new(&data)?;
        let cache = cache::Cache::open(path.as_ref())?;
        let mut symbols = symbols::ClassSymbols::new();
        symbols::extend_class_symbols(&data, &mut symbols)?;
        while let Some(option) = args.next() {
            if option != "--symbol-image" {
                return Err("expected --symbol-image <image>".into());
            }
            let path = args.next().ok_or("missing symbol image path")?;
            let data = fs::read(path).map_err(|error| error.to_string())?;
            symbols::extend_class_symbols(&data, &mut symbols)?;
        }
        return write_json(&if command == "categories" {
            let mut category_symbols = symbols::ClassSymbols::new();
            symbols::extend_prefixed_symbols(
                &data,
                symbols::CATEGORY_PREFIX,
                &mut category_symbols,
            )?;
            categories::decode(&image, &cache, &symbols, &category_symbols)?
        } else {
            swift_stubs::decode(&image, &cache, &symbols)?
        });
    }
    if let Some(
        command @ ("swift-context" | "swift-nominal" | "swift-extension" | "swift-anonymous"
        | "swift-generic" | "swift-symbolic" | "swift-stub"),
    ) = command.to_str()
    {
        let address = args.next().ok_or("expected a Swift metadata address")?;
        let address = hex_address(&address)?;
        let limit = if command == "swift-symbolic" {
            args.next()
                .map(|arg| {
                    arg.to_str()
                        .and_then(|arg| arg.parse().ok())
                        .ok_or("invalid symbolic-name byte limit")
                })
                .transpose()?
                .unwrap_or(4096)
        } else {
            0
        };
        if args.next().is_some() {
            return Err("too many Swift metadata arguments".into());
        }
        let cache = cache::Cache::open(path.as_ref())?;
        let result = match command {
            "swift-context" => swift_context::context_chain(&cache, address)?,
            "swift-nominal" => swift_context::nominal_context(&cache, address)?,
            "swift-extension" => swift_context::extension_context(&cache, address)?,
            "swift-anonymous" => swift_context::anonymous_context(&cache, address)?,
            "swift-generic" => swift_generic::decode(&cache, address)?,
            "swift-symbolic" => swift_symbolic::decode(&cache, address, limit, 8)?,
            "swift-stub" => swift_stub::descriptor_details(&cache, address),
            _ => unreachable!(),
        };
        return write_json(&result);
    }
    let decode = match command.to_str() {
        Some("numbers") => {
            Some(number_literals::decode as fn(&macho::Image<'_>, &cache::Cache) -> _)
        }
        Some("collections") => Some(collection_literals::decode as _),
        Some("data-literals") => Some(data_literals::decode as _),
        Some("references") => Some(objc_references::decode as _),
        _ => None,
    };
    if let Some(decode) = decode {
        let image = args.next().ok_or("expected an extracted image path")?;
        if args.next().is_some() {
            return Err("expected exactly one extracted image path".into());
        }
        let data = fs::read(image).map_err(|error| error.to_string())?;
        let image = macho::Image::new(&data)?;
        let cache = cache::Cache::open(path.as_ref())?;
        return write_json(&decode(&image, &cache)?);
    }
    if command == "properties" || command == "protocol-refs" || command == "protocol-graph" {
        let pointers = args
            .map(|arg| hex_address(&arg))
            .collect::<Result<Vec<_>, _>>()?;
        let cache = cache::Cache::open(path.as_ref())?;
        if command == "protocol-graph" {
            return write_json(&protocols::graph(&cache, &pointers)?);
        }
        let [pointer] = pointers.as_slice() else {
            return Err("expected one property or protocol list pointer".into());
        };
        return write_json(&if command == "properties" {
            properties::decode(&cache, *pointer)?
        } else {
            protocols::references(&cache, *pointer)?
        });
    }
    if command == "inventory" && args.next().is_none() {
        let data = fs::read(path).map_err(|e| e.to_string())?;
        let image = macho::Image::new(&data)?;
        return inventory::write(
            &image,
            &mut std::io::BufWriter::new(std::io::stdout().lock()),
        );
    }
    if command == "inventory-json" && args.next().is_none() {
        let data = fs::read(path).map_err(|e| e.to_string())?;
        let image = macho::Image::new(&data)?;
        let result = json_inventory::inventory(&image)?;
        return write_json(&result);
    }
    if command != "sections" || args.next().is_some() {
        return Err("usage: objc-list sections <rebased-image>".into());
    }
    let data = fs::read(path).map_err(|e| e.to_string())?;
    for section in macho::sections(&data)? {
        if section.name.starts_with("__objc") {
            println!(
                "{}\t{}\t{:#x}\t{}",
                section.segment, section.name, section.address, section.size
            );
        }
    }
    Ok(())
}
fn main() {
    if let Err(error) = run() {
        eprintln!("objc-list: {error}");
        process::exit(1);
    }
}
