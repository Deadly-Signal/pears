// SPDX-License-Identifier: MIT
//! Compare every unique local method signature in the first-window classes
//! against Tahoe schema-9 methods while retaining reference image provenance.
use serde_json::{json, Value};
use std::{
    collections::{BTreeMap, BTreeSet},
    env, fs, io,
    process::ExitCode,
};

const CLASSES: [&str; 19] = [
    "NSAccessibilityElement",
    "NSApplication",
    "NSButton",
    "NSClipView",
    "NSColor",
    "NSControl",
    "NSEvent",
    "NSGraphicsContext",
    "NSImage",
    "NSMenu",
    "NSMenuItem",
    "NSPanel",
    "NSResponder",
    "NSScrollView",
    "NSScreen",
    "NSTextField",
    "NSView",
    "NSViewController",
    "NSWindow",
];

type Signature = (String, String, String); // side, selector, raw encoding
type Provenance = BTreeMap<Signature, BTreeSet<String>>;

fn origins(value: &Value) -> BTreeSet<String> {
    value
        .as_array()
        .into_iter()
        .flatten()
        .filter_map(Value::as_str)
        .map(str::to_owned)
        .collect()
}

fn is_appkit_image(path: &str) -> bool {
    path.contains("/AppKit.framework/Versions/")
        && path.rsplit('/').next().is_some_and(|name| name == "AppKit")
}

fn signature_row(signature: &Signature, sources: &BTreeSet<String>) -> Value {
    json!({
        "side": signature.0,
        "selector": signature.1,
        "types": signature.2,
        "sources": sources,
    })
}

fn reference_methods(class: &Value, side: &str) -> Result<Provenance, String> {
    let methods = class[side]["methods"]
        .as_array()
        .ok_or_else(|| format!("missing {side} methods"))?;
    let mut out = Provenance::new();
    for method in methods {
        let selector = method["selector"]
            .as_str()
            .ok_or("reference method missing selector")?;
        let types = method["types"]
            .as_str()
            .ok_or("reference method missing types")?;
        let signature = (
            if side == "instance" { "-" } else { "+" }.to_owned(),
            selector.to_owned(),
            types.to_owned(),
        );
        let source_set = out.entry(signature).or_default();
        let paths = origins(&method["origin"]);
        if paths.is_empty() {
            source_set.insert("<unknown source image>".into());
        } else {
            source_set.extend(paths);
        }
    }
    Ok(out)
}

fn local_methods(raw: &Value, class: &str) -> Result<Provenance, String> {
    let methods = raw["methods"].as_array().ok_or("missing local methods")?;
    let mut out = Provenance::new();
    for method in methods.iter().filter(|m| m["class"] == class) {
        let side = method["side"].as_str().ok_or("local method missing side")?;
        if side != "+" && side != "-" {
            return Err(format!("invalid local method side {side:?}"));
        }
        let selector = method["selector"]
            .as_str()
            .ok_or("local method missing selector")?;
        let types = method["types"]
            .as_str()
            .ok_or("local method missing types")?;
        let source = method["source"]
            .as_str()
            .ok_or("local method missing source")?;
        out.entry((side.into(), selector.into(), types.into()))
            .or_default()
            .insert(source.into());
    }
    Ok(out)
}

fn compare(reference: &Value, local: &Value) -> Result<Value, String> {
    if reference["schema"] != 1 {
        return Err("expected appkit-abi schema 1 report".into());
    }
    let reference_classes = reference["classes"]
        .as_object()
        .ok_or("missing reference classes")?;
    let method_entries = local["methods"].as_array().ok_or("missing local methods")?;
    let local_class_names: BTreeSet<_> = method_entries
        .iter()
        .filter_map(|method| method["class"].as_str())
        .collect();
    for name in CLASSES {
        if !reference_classes.contains_key(name) {
            return Err(format!("reference inventory missing {name}"));
        }
        if !local_class_names.contains(name) {
            return Err(format!("local inventory missing {name}"));
        }
    }

    let mut rows = Vec::new();
    let (
        mut total_matches,
        mut total_target_only,
        mut total_appkit_only,
        mut total_external_only,
        mut total_mixed,
        mut total_unknown,
    ) = (0, 0, 0, 0, 0, 0);
    for name in CLASSES {
        let mut reference_all = Provenance::new();
        let mut reference_appkit = Provenance::new();
        let mut reference_external = Provenance::new();
        let mut reference_unknown = Provenance::new();
        for side in ["instance", "class"] {
            for (signature, sources) in reference_methods(&reference_classes[name], side)? {
                for source in sources {
                    let destination = if source == "<unknown source image>" {
                        &mut reference_unknown
                    } else if is_appkit_image(&source) {
                        &mut reference_appkit
                    } else {
                        &mut reference_external
                    };
                    destination
                        .entry(signature.clone())
                        .or_default()
                        .insert(source.clone());
                    reference_all
                        .entry(signature.clone())
                        .or_default()
                        .insert(source);
                }
            }
        }
        let mut target = Provenance::new();
        for side in ["+", "-"] {
            for (signature, sources) in local_methods(local, name)? {
                if signature.0 == side {
                    target.entry(signature).or_default().extend(sources);
                }
            }
        }

        let mut matches = Vec::new();
        let mut target_only = Vec::new();
        let mut appkit_only = Vec::new();
        let mut external_only = Vec::new();
        let mut mixed_only = Vec::new();
        let mut unknown_only = Vec::new();
        for (signature, target_sources) in &target {
            if let Some(reference_sources) = reference_all.get(signature) {
                matches.push(json!({
                    "side": signature.0,
                    "selector": signature.1,
                    "types": signature.2,
                    "local_sources": target_sources,
                    "reference_sources": reference_sources,
                }));
            } else {
                target_only.push(signature_row(signature, target_sources));
            }
        }
        for (signature, sources) in &reference_all {
            if !target.contains_key(signature) {
                let has_appkit = sources.iter().any(|source| is_appkit_image(source));
                let has_external = sources
                    .iter()
                    .any(|source| source != "<unknown source image>" && !is_appkit_image(source));
                let has_unknown = sources.contains("<unknown source image>");
                let row = signature_row(signature, sources);
                if has_appkit && has_external {
                    mixed_only.push(row);
                } else if has_appkit {
                    appkit_only.push(row);
                } else if has_external {
                    external_only.push(row);
                } else if has_unknown {
                    unknown_only.push(row);
                }
            }
        }
        let (matched, target_count, appkit_count, external_count) = (
            matches.len(),
            target_only.len(),
            appkit_only.len(),
            external_only.len(),
        );
        total_matches += matched;
        total_target_only += target_count;
        total_appkit_only += appkit_count;
        total_external_only += external_count;
        total_mixed += mixed_only.len();
        total_unknown += unknown_only.len();
        rows.push(json!({
            "class": name,
            "counts": {
                "local_unique": target.len(),
                "reference_unique": reference_all.len(),
                "exact_matches": matched,
                "target_only": target_count,
                "reference_only_appkit": appkit_count,
                "reference_only_external": external_count,
                "reference_only_mixed": mixed_only.len(),
                "reference_only_unknown": unknown_only.len(),
            },
            "exact_matches": matches,
            "target_only": target_only,
            "reference_only_appkit": appkit_only,
            "reference_only_external": external_only,
            "reference_only_mixed": mixed_only,
            "reference_only_unknown": unknown_only,
        }));
    }
    Ok(json!({
        "schema": 1,
        "comparison": "unique exact Objective-C method signatures",
        "provenance_rule": "Tahoe AppKit, known external, and unknown source images are classified separately",
        "summary": {
            "classes": rows.len(),
            "exact_matches": total_matches,
            "target_only": total_target_only,
            "reference_only_appkit": total_appkit_only,
            "reference_only_external": total_external_only,
            "reference_only_mixed": total_mixed,
            "reference_only_unknown": total_unknown,
        },
        "classes_detail": rows,
    }))
}

fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    let (format, paths) = if args.first().is_some_and(|arg| arg.starts_with("--format=")) {
        let format = args[0].trim_start_matches("--format=");
        (format, &args[1..])
    } else {
        ("json", args.as_slice())
    };
    if !["json", "summary", "both"]
        .iter()
        .any(|candidate| *candidate == format)
    {
        return Err("format must be json, summary, or both".into());
    }
    let [reference_path, local_path] = paths else {
        return Err("usage: compare-inventory [--format=json|summary|both] <tahoe-abi.json> <local-raw.json>".into());
    };
    let read = |path: &str| -> Result<Value, String> {
        serde_json::from_slice(&fs::read(path).map_err(|e| format!("{path}: {e}"))?)
            .map_err(|e| format!("{path}: {e}"))
    };
    let report = compare(&read(reference_path)?, &read(local_path)?)?;
    if format == "summary" || format == "both" {
        let summary = &report["summary"];
        eprintln!(
            "{} classes: {} exact, {} local-only, {} Tahoe-AppKit-only, {} external-only, {} mixed-source-only, {} unknown-source-only signatures",
            summary["classes"], summary["exact_matches"], summary["target_only"],
            summary["reference_only_appkit"], summary["reference_only_external"],
            summary["reference_only_mixed"], summary["reference_only_unknown"]
        );
    }
    if format == "json" || format == "both" {
        serde_json::to_writer_pretty(io::stdout().lock(), &report).map_err(|e| e.to_string())?;
        println!();
    }
    Ok(())
}

fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(error) => {
            eprintln!("compare-inventory: {error}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn inputs() -> (Value, Value) {
        let mut reference_classes = serde_json::Map::new();
        let mut local_classes = serde_json::Map::new();
        for name in CLASSES {
            let methods = json!({
                "instance": {"methods": [
                    {"selector":"shared", "types":"v16@0:8", "origin":["/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit"]},
                    {"selector":"shared", "types":"v16@0:8", "origin":["/System/Library/PrivateFrameworks/Other.framework/Other"]},
                    {"selector":"localOnly", "types":"i16@0:8", "origin":["/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit"]},
                    {"selector":"externalOnly", "types":"v16@0:8", "origin":["/System/Library/PrivateFrameworks/Other.framework/Other"]}
                    ,{"selector":"mixedOnly", "types":"v16@0:8", "origin":["/System/Library/Frameworks/AppKit.framework/Versions/C/AppKit", "/System/Library/PrivateFrameworks/Other.framework/Other"]}
                ]},
                "class": {"methods": []}
            });
            reference_classes.insert(name.into(), methods);
            local_classes.insert(name.into(), json!({}));
        }
        let mut methods = Vec::new();
        for name in CLASSES.iter().filter(|name| **name != "NSWindow") {
            methods.push(json!({"class":name, "side":"-", "selector":"placeholder", "types":"v16@0:8", "source":"class"}));
        }
        methods.push(json!({"class":"NSWindow", "side":"-", "selector":"shared", "types":"v16@0:8", "source":"class"}));
        methods.push(json!({"class":"NSWindow", "side":"-", "selector":"targetOnly", "types":"c16@0:8", "source":"Category"}));
        (
            json!({"schema":1,"classes":reference_classes}),
            json!({"classes":local_classes,"methods":methods}),
        )
    }

    #[test]
    fn reports_unique_signatures_and_separates_appkit_and_external_reference_only() {
        let (reference, local) = inputs();
        let result = compare(&reference, &local).unwrap();
        let row = result["classes_detail"]
            .as_array()
            .unwrap()
            .iter()
            .find(|row| row["class"] == "NSWindow")
            .unwrap();
        assert_eq!(row["counts"]["exact_matches"], 1);
        assert_eq!(row["counts"]["target_only"], 1);
        assert_eq!(row["counts"]["reference_only_appkit"], 1);
        assert_eq!(row["counts"]["reference_only_external"], 1);
        assert_eq!(row["counts"]["reference_only_mixed"], 1);
        assert_eq!(
            row["exact_matches"][0]["reference_sources"]
                .as_array()
                .unwrap()
                .len(),
            2
        );
        assert_eq!(
            row["reference_only_external"][0]["sources"][0],
            "/System/Library/PrivateFrameworks/Other.framework/Other"
        );
    }

    #[test]
    fn rejects_incomplete_inventories() {
        let (reference, local) = inputs();
        assert!(compare(&json!({"schema":1,"classes":{}}), &local).is_err());
        assert!(compare(&reference, &json!({"classes":{},"methods":[]})).is_err());
    }
}
