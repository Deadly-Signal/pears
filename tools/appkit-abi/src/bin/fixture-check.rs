// SPDX-License-Identifier: MIT
//! Compare a fixture's AppKit chained imports and Tahoe's explicit CoreText
//! reexport declarations against already captured LLVM export-trie reports.
use serde_json::{json, Value};
use std::{collections::BTreeSet, env, fs, io, process::ExitCode};

fn appkit_imports(dump: &str) -> Result<BTreeSet<String>, String> {
    if !dump.contains("chained fixups header (LC_DYLD_CHAINED_FIXUPS)") {
        return Err("fixture has no recognized chained-fixups header".into());
    }
    let mut imports = BTreeSet::new();
    let mut in_import = false;
    let mut appkit = false;
    let mut count = 0;
    for line in dump.lines() {
        let line = line.trim();
        if line.starts_with("dyld chained import[") {
            in_import = true;
            appkit = false;
            count += 1;
        } else if in_import && line.starts_with("lib_ordinal = ") {
            appkit = line.ends_with("(AppKit)");
        } else if in_import && line.starts_with("name_offset = ") {
            if appkit {
                let name = line
                    .split_once(" (")
                    .and_then(|(_, s)| s.strip_suffix(')'))
                    .ok_or("invalid chained import name")?;
                imports.insert(name.to_owned());
            }
            in_import = false;
        }
    }
    if count == 0 || imports.is_empty() {
        return Err("no chained imports or no AppKit imports found".into());
    }
    Ok(imports)
}

fn analyze(appkit: &Value, coretext: &Value, fixture: &str) -> Result<Value, String> {
    let direct = |v: &Value| -> Result<serde_json::Map<String, Value>, String> {
        v["target_direct"]
            .as_object()
            .cloned()
            .ok_or("missing target_direct".into())
    };
    let pear = direct(appkit)?;
    let core = direct(coretext)?;
    let explicit = appkit["reference_explicit"]
        .as_object()
        .ok_or("missing reference_explicit")?;
    let mut resolved = Vec::new();
    let mut unresolved = Vec::new();
    for (name, origins) in explicit {
        for origin in origins.as_array().ok_or("invalid reexport origins")? {
            let origin = origin.as_str().ok_or("invalid reexport origin")?;
            let (_, target) = origin
                .rsplit_once(" -> ")
                .ok_or("invalid reexport description")?;
            let (library, imported) = target.split_once(':').ok_or("invalid reexport target")?;
            let row = json!({"export":name,"library":library,"imported":imported});
            if library == "CoreText" && core.contains_key(imported) {
                resolved.push(row);
            } else {
                unresolved.push(row);
            }
        }
    }
    let imports = appkit_imports(fixture)?;
    let present: Vec<_> = imports
        .iter()
        .filter(|name| pear.contains_key(*name))
        .collect();
    let missing: Vec<_> = imports
        .iter()
        .filter(|name| !pear.contains_key(*name))
        .collect();
    Ok(json!({
        "explicit_reexports_resolved_to_coretext_direct": resolved,
        "explicit_reexports_unresolved": unresolved,
        "fixture_appkit_imports_present": present,
        "fixture_appkit_imports_missing": missing,
    }))
}

fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    let [a, c, f] = args.as_slice() else {
        return Err("usage: fixture-check <appkit-comparison.json> <coretext-comparison.json> <fixture-chained-fixups.txt>".into());
    };
    let read_json = |p: &str| -> Result<Value, String> {
        serde_json::from_slice(&fs::read(p).map_err(|e| format!("{p}: {e}"))?)
            .map_err(|e| format!("{p}: {e}"))
    };
    let result = analyze(
        &read_json(a)?,
        &read_json(c)?,
        &fs::read_to_string(f).map_err(|e| e.to_string())?,
    )?;
    serde_json::to_writer_pretty(io::stdout().lock(), &result).map_err(|e| e.to_string())
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("fixture-check: {e}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn checks_alias_and_ordinal() {
        let a = json!({"reference_explicit":{"_alias":["AppKit -> CoreText:_original"]},"target_direct":{"_present":["pear"]}});
        let c = json!({"target_direct":{"_original":["CoreText"]}});
        let fixture = "chained fixups header (LC_DYLD_CHAINED_FIXUPS)\ndyld chained import[0]\n  lib_ordinal = 1 (AppKit)\n  name_offset = 1 (_present)\ndyld chained import[1]\n  lib_ordinal = 2 (Other)\n  name_offset = 2 (_ignored)\ndyld chained import[2]\n  lib_ordinal = 1 (AppKit)\n  name_offset = 3 (_missing)\n";
        let result = analyze(&a, &c, fixture).unwrap();
        assert_eq!(
            result["explicit_reexports_resolved_to_coretext_direct"]
                .as_array()
                .unwrap()
                .len(),
            1
        );
        assert_eq!(
            result["fixture_appkit_imports_missing"],
            json!(["_missing"])
        );
        assert!(appkit_imports("Bind table:").is_err());
    }
}
