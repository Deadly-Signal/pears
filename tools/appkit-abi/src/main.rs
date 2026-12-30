// SPDX-License-Identifier: MIT
//! Extract the first-window class ABI from objc-list schema 9 JSON Lines.
//! The report is a cache artifact: do not commit extracted Apple metadata.

use serde_json::{json, Value};
use std::{
    collections::BTreeMap,
    env,
    fs::File,
    io::{self, BufRead, BufReader, Write},
    process::ExitCode,
};

const CLASSES: [&str; 31] = [
    "NSApplication",
    "NSAlert",
    "NSBox",
    "NSResponder",
    "NSWindow",
    "NSWindowController",
    "NSView",
    "NSButton",
    "NSImage",
    "NSTextField",
    "NSControl",
    "NSMenu",
    "NSMenuItem",
    "NSScrollView",
    "NSClipView",
    "NSEvent",
    "NSGraphicsContext",
    "NSColor",
    "NSAccessibilityElement",
    "NSScreen",
    "NSPanel",
    "NSViewController",
    "NSPathControl",
    "NSPathControlItem",
    "NSStatusBar",
    "NSStatusBarButton",
    "NSToolbar",
    "NSToolbarItem",
    // macOS 26 (Tahoe) additions.
    "NSGlassEffectView",
    "NSGlassEffectContainerView",
    "NSBackgroundExtensionView",
];

fn field<'a>(value: &'a Value, key: &str) -> Result<&'a Value, String> {
    value
        .get(key)
        .ok_or_else(|| format!("missing field: {key}"))
}

fn side(value: &Value) -> Result<Value, String> {
    let methods = field(field(value, "methods")?, "lists")?
        .as_array()
        .ok_or("method lists must be an array")?;
    let mut selected = Vec::new();
    for list in methods {
        for method in field(list, "methods")?
            .as_array()
            .ok_or("methods must be an array")?
        {
            selected.push(json!({
                "selector": field(method, "selector")?,
                "types": field(method, "types")?,
                "origin": list.get("image").and_then(|image| image.get("paths")),
            }));
        }
    }
    let mut protocols = Vec::new();
    for list in field(value, "protocols")?
        .as_array()
        .ok_or("protocol lists must be an array")?
    {
        for protocol in field(list, "protocols")?
            .as_array()
            .ok_or("protocols must be an array")?
        {
            protocols.push(json!({
                "name": field(protocol, "name")?,
                "origin": list.get("image").and_then(|image| image.get("paths")),
            }));
        }
    }
    Ok(json!({"methods":selected,"protocols":protocols}))
}

fn extract(reader: impl BufRead) -> Result<Value, String> {
    let mut header = None;
    let mut found = BTreeMap::new();
    for (index, line) in reader.lines().enumerate() {
        let line = line.map_err(|error| error.to_string())?;
        let record: Value =
            serde_json::from_str(&line).map_err(|error| format!("line {}: {error}", index + 1))?;
        if record["kind"] == "header" {
            if header.is_some() || record["schema"] != 9 || record["scope"] != "image" {
                return Err("expected exactly one schema 9 image header".into());
            }
            header = Some(());
        }
        if record["kind"] != "class" {
            continue;
        }
        let metadata = field(&record, "metadata")?;
        let Some(name) = metadata["name"].as_str() else {
            continue;
        };
        if !CLASSES.contains(&name) {
            continue;
        }
        let details = field(&record, "details")?;
        let entry = json!({
            "superclass": field(metadata, "superclass")?,
            "instance_start": field(metadata, "instance_start")?,
            "instance_size": field(metadata, "instance_size")?,
            "ivars": field(metadata, "ivars")?,
            "instance": side(field(details, "instance")?)?,
            "class": side(field(details, "class")?)?,
        });
        if found.insert(name.to_owned(), entry).is_some() {
            return Err(format!("duplicate class: {name}"));
        }
    }
    if header.is_none() {
        return Err("missing schema 9 image header".into());
    }
    for class in CLASSES {
        if !found.contains_key(class) {
            return Err(format!("missing first-window class: {class}"));
        }
    }
    Ok(json!({
        "schema": 1,
        "scope": "first-window and desktop class metadata; includes category contributions",
        "classes": found,
    }))
}

fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    let [path] = args.as_slice() else {
        return Err("usage: appkit-abi <objc-list-schema9.jsonl>".into());
    };
    let file = File::open(path).map_err(|error| format!("{path}: {error}"))?;
    let report = extract(BufReader::new(file))?;
    serde_json::to_writer_pretty(io::stdout().lock(), &report)
        .map_err(|error| error.to_string())?;
    writeln!(io::stdout().lock()).map_err(|error| error.to_string())
}

fn main() -> ExitCode {
    if let Err(error) = run() {
        eprintln!("appkit-abi: {error}");
        ExitCode::FAILURE
    } else {
        ExitCode::SUCCESS
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn fixture() -> String {
        let mut records = vec![json!({"kind":"header","schema":9,"scope":"image"})];
        for name in CLASSES {
            let side = json!({
                "methods":{"lists":[{"image":{"paths":["/category"]},"methods":[
                    {"selector":"draw:","types":"v24@0:8@16"}
                ]}]},
                "protocols":[{"image":{"paths":["/base"]},"protocols":[{"name":"Example"}]}]
            });
            records.push(json!({
                "kind":"class",
                "metadata":{"name":name,"superclass":"NSObject","instance_start":8,
                    "instance_size":16,"ivars":[{"name":"_value","offset":8}]},
                "details":{"instance":side,"class":{"methods":{"lists":[]},"protocols":[]}}
            }));
        }
        records
            .iter()
            .map(Value::to_string)
            .collect::<Vec<_>>()
            .join("\n")
    }

    #[test]
    fn extracts_sides_and_category_provenance() {
        let result = extract(fixture().as_bytes()).unwrap();
        assert_eq!(
            result["classes"]["NSWindow"]["instance"]["methods"][0]["origin"][0],
            "/category"
        );
        assert_eq!(
            result["classes"]["NSWindow"]["instance"]["protocols"][0]["name"],
            "Example"
        );
        assert_eq!(result["classes"]["NSWindow"]["ivars"][0]["offset"], 8);
    }

    #[test]
    fn rejects_missing_classes_and_wrong_schema() {
        assert!(
            extract("{\"kind\":\"header\",\"schema\":9,\"scope\":\"image\"}".as_bytes()).is_err()
        );
        assert!(extract(fixture().replace("\"schema\":9", "\"schema\":1").as_bytes()).is_err());
    }
}
