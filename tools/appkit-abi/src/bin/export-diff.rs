// SPDX-License-Identifier: MIT
//! Compare LLVM export-trie dumps without treating the Mach-O symbol table as
//! dyld's export namespace. Each input line is a dump, not a Mach-O image.

use serde_json::json;
use std::{collections::BTreeMap, env, fs, io, process::ExitCode};

#[derive(Default)]
struct Exports {
    direct: BTreeMap<String, Vec<String>>,
    explicit: BTreeMap<String, Vec<String>>,
}

fn add_dump(exports: &mut Exports, origin: &str, dump: &str) -> Result<(), String> {
    let mut header = false;
    for line in dump.lines() {
        let line = line.trim();
        if line == "Exports trie:" {
            header = true;
            continue;
        }
        if line.is_empty() || !header {
            continue;
        }
        if let Some(rest) = line.strip_prefix("[re-export] ") {
            let (symbol, description) = rest
                .split_once(" (")
                .ok_or_else(|| format!("{origin}: invalid reexport: {line}"))?;
            let description = description
                .strip_suffix(')')
                .ok_or("unterminated reexport")?;
            let (imported, source) = if let Some(source) = description.strip_prefix("from ") {
                (symbol, source)
            } else {
                description
                    .split_once(" from ")
                    .ok_or("invalid reexport source")?
            };
            if symbol.is_empty() || source.is_empty() || imported.is_empty() {
                return Err("empty reexport symbol or source".into());
            }
            exports
                .explicit
                .entry(symbol.into())
                .or_default()
                .push(format!("{origin} -> {source}:{imported}"));
        } else if let Some(rest) = line.strip_prefix("0x") {
            let (address, rest) = rest
                .split_once(char::is_whitespace)
                .ok_or_else(|| format!("{origin}: invalid direct export: {line}"))?;
            if address.is_empty() || !address.chars().all(|c| c.is_ascii_hexdigit()) {
                return Err(format!("{origin}: invalid export address: {line}"));
            }
            let symbol = rest
                .split_whitespace()
                .next()
                .ok_or("missing export name")?;
            exports
                .direct
                .entry(symbol.into())
                .or_default()
                .push(origin.into());
        } else {
            return Err(format!("{origin}: unknown export-trie line: {line}"));
        }
    }
    if !header {
        return Err(format!("{origin}: missing Exports trie header"));
    }
    Ok(())
}

fn compare(reference: &Exports, target: &Exports) -> serde_json::Value {
    let mut reference_names = reference.direct.clone();
    for (name, origins) in &reference.explicit {
        reference_names
            .entry(name.clone())
            .or_default()
            .extend(origins.clone());
    }
    let mut target_names = target.direct.clone();
    for (name, origins) in &target.explicit {
        target_names
            .entry(name.clone())
            .or_default()
            .extend(origins.clone());
    }
    let missing: Vec<_> = reference_names
        .keys()
        .filter(|name| !target_names.contains_key(*name))
        .collect();
    let common = reference_names.len() - missing.len();
    json!({
        "reference_direct_symbols": reference.direct.len(),
        "reference_explicit_reexports": reference.explicit.len(),
        "reference_observed_names": reference_names.len(),
        "target_direct_symbols": target.direct.len(),
        "target_explicit_reexports": target.explicit.len(),
        "target_observed_names": target_names.len(),
        "common_names": common,
        "missing_names": missing,
        "reference_direct": reference.direct,
        "reference_explicit": reference.explicit,
        "target_direct": target.direct,
        "target_explicit": target.explicit,
    })
}

fn read_manifest(path: &str) -> Result<Exports, String> {
    let mut exports = Exports::default();
    let content = fs::read_to_string(path).map_err(|e| format!("{path}: {e}"))?;
    if content.lines().next().is_none() {
        return Err(format!("{path}: empty manifest"));
    }
    for line in content.lines() {
        let (origin, dump_path) = line
            .split_once('\t')
            .ok_or("expected origin<TAB>dump path")?;
        let dump = fs::read_to_string(dump_path).map_err(|e| format!("{dump_path}: {e}"))?;
        add_dump(&mut exports, origin, &dump)?;
    }
    Ok(exports)
}

fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    if args.len() != 2 {
        return Err("usage: export-diff <reference-dump-manifest> <target-dump-manifest>".into());
    }
    let reference = read_manifest(&args[0])?;
    let target = read_manifest(&args[1])?;
    serde_json::to_writer_pretty(io::stdout().lock(), &compare(&reference, &target))
        .map_err(|e| e.to_string())
}

fn main() -> ExitCode {
    if let Err(error) = run() {
        eprintln!("export-diff: {error}");
        ExitCode::FAILURE
    } else {
        ExitCode::SUCCESS
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn distinguishes_direct_and_named_reexports() {
        let mut reference = Exports::default();
        add_dump(
            &mut reference,
            "A",
            "Exports trie:\n0x1234 _foo\n[re-export] _bar (_other from B)\n",
        )
        .unwrap();
        let mut target = Exports::default();
        add_dump(&mut target, "P", "Exports trie:\n0x9876 _bar\n").unwrap();
        let report = compare(&reference, &target);
        assert_eq!(report["reference_direct_symbols"], 1);
        assert_eq!(report["reference_explicit_reexports"], 1);
        assert_eq!(report["reference_explicit"]["_bar"][0], "A -> B:_other");
        assert_eq!(report["common_names"], 1);
        assert_eq!(report["missing_names"][0], "_foo");
    }

    #[test]
    fn refuses_unknown_or_missing_format() {
        let mut exports = Exports::default();
        assert!(add_dump(&mut exports, "A", "Exports trie:\n[unknown] _foo\n").is_err());
        assert!(add_dump(&mut exports, "A", "not a trie").is_err());
    }
}
