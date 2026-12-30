// SPDX-License-Identifier: MIT
//! Compare selected raw encodings without normalizing ABI-significant bytes.
use serde_json::{json, Value};
use std::{collections::BTreeSet, env, fs, io, process::ExitCode};

fn compare(spec: &[Value], tahoe: &Value, pear: &Value) -> Result<Value, String> {
    let classes = tahoe["classes"]
        .as_object()
        .ok_or("missing Tahoe classes")?;
    let methods = pear["methods"].as_array().ok_or("missing pear methods")?;
    let mut rows = Vec::new();
    for item in spec {
        let field = |name| item[name].as_str().ok_or_else(|| format!("missing {name}"));
        let (class, side, selector) = (field("class")?, field("side")?, field("selector")?);
        let side_key = match side {
            "+" => "class",
            "-" => "instance",
            _ => return Err("invalid side".into()),
        };
        let tahoe_methods = classes
            .get(class)
            .and_then(|c| c[side_key]["methods"].as_array())
            .ok_or_else(|| format!("missing Tahoe {class} {side_key} methods"))?;
        let mut a = BTreeSet::new();
        let mut b = BTreeSet::new();
        let mut sources = BTreeSet::new();
        for method in tahoe_methods {
            if method["selector"] == selector {
                a.insert(
                    method["types"]
                        .as_str()
                        .ok_or("missing Tahoe types")?
                        .to_owned(),
                );
            }
        }
        for method in methods {
            if method["class"] == class && method["side"] == side && method["selector"] == selector
            {
                b.insert(
                    method["types"]
                        .as_str()
                        .ok_or("missing pear types")?
                        .to_owned(),
                );
                sources.insert(
                    method["source"]
                        .as_str()
                        .ok_or("missing source")?
                        .to_owned(),
                );
            }
        }
        let common: Vec<_> = a.intersection(&b).cloned().collect();
        let status = if a.is_empty() {
            "reference_not_found"
        } else if b.is_empty() {
            "target_not_found"
        } else if common.is_empty() {
            "different"
        } else {
            "matching_encoding"
        };
        rows.push(json!({"class":class,"side":side,"selector":selector,"reference_encodings":a,"target_encodings":b,"target_sources":sources,"matching_encodings":common,"status":status}));
    }
    let mut class_layouts = Vec::new();
    let target_classes = pear["classes"].as_object();
    for (name, reference) in classes {
        let Some(target) = target_classes.and_then(|items| items.get(name)) else {
            class_layouts.push(json!({"class":name,"status":"target_class_missing"}));
            continue;
        };
        let reference_ivars = reference["ivars"]
            .as_array()
            .ok_or("missing reference ivars")?;
        let target_ivars = target["ivars"].as_array().ok_or("missing target ivars")?;
        let normalize_layout = |ivars: &[Value]| -> Vec<Value> {
            ivars
                .iter()
                .map(|ivar| {
                    json!({
                        "name":ivar["name"],
                        "offset":ivar["offset"],
                            "alignment_log2":ivar["alignment_log2"],
                        "size":ivar["size"],
                    })
                })
                .collect()
        };
        let reference_layout = normalize_layout(reference_ivars);
        let target_layout = normalize_layout(target_ivars);
        let reference_types: Vec<_> = reference_ivars
            .iter()
            .map(|ivar| ivar["type"].clone())
            .collect();
        let target_types: Vec<_> = target_ivars
            .iter()
            .map(|ivar| ivar["type"].clone())
            .collect();
        let start_matches = reference["instance_start"] == target["instance_start"];
        let size_matches = reference["instance_size"] == target["instance_size"];
        let ivar_layout_matches = reference_layout == target_layout;
        let ivar_types_match = reference_types == target_types;
        let superclass_status = match target["superclass"].as_str() {
            Some(superclass) if superclass == reference["superclass"] => "matching_superclass",
            Some(_) => "different_superclass",
            None => "external_superclass_unresolved",
        };
        let fields_match = start_matches && size_matches && ivar_layout_matches && ivar_types_match;
        class_layouts.push(json!({
            "class":name,
            "reference_superclass":reference["superclass"],
            "target_superclass":target["superclass"],
            "superclass_status":superclass_status,
            "reference_instance_start":reference["instance_start"],
            "target_instance_start":target["instance_start"],
            "reference_instance_size":reference["instance_size"],
            "target_instance_size":target["instance_size"],
            "instance_start_matches":start_matches,
            "instance_size_matches":size_matches,
            "ivar_layout_matches":ivar_layout_matches,
            "ivar_type_encodings_match":ivar_types_match,
            "reference_ivars":reference_ivars,
            "target_ivars":target_ivars,
            "status":if fields_match && superclass_status == "matching_superclass" {
                "matching_abi_layout"
            } else if fields_match && superclass_status == "external_superclass_unresolved" {
                "matching_layout_superclass_unverified"
            } else if start_matches && size_matches && ivar_layout_matches && superclass_status != "different_superclass" {
                "matching_memory_layout_different_ivar_types"
            } else {
                "different_memory_layout"
            },
        }));
    }
    let matching_layouts = class_layouts
        .iter()
        .filter(|row| row["status"] == "matching_abi_layout")
        .count();
    let matching_memory_layouts = class_layouts
        .iter()
        .filter(|row| {
            row["status"] == "matching_abi_layout"
                || row["status"] == "matching_layout_superclass_unverified"
                || row["status"] == "matching_memory_layout_different_ivar_types"
        })
        .count();
    let unresolved_superclasses = class_layouts
        .iter()
        .filter(|row| row["superclass_status"] == "external_superclass_unresolved")
        .count();
    let matching_methods = rows
        .iter()
        .filter(|row| row["status"] == "matching_encoding")
        .count();
    Ok(json!({
        "summary": {
            "class_layouts_compared": class_layouts.len(),
            "matching_class_layouts": matching_layouts,
            "different_class_layouts": class_layouts.len() - matching_layouts,
            "matching_memory_layouts": matching_memory_layouts,
            "external_superclasses_unresolved": unresolved_superclasses,
            "methods_compared": rows.len(),
            "matching_method_encodings": matching_methods,
            "different_or_missing_method_encodings": rows.len() - matching_methods,
        },
        "classes":class_layouts,
        "methods":rows,
        "unresolved_external_categories":pear["unresolved_external_categories"]
    }))
}
fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    let [s, a, b] = args.as_slice() else {
        return Err("usage: compare-raw <selectors.json> <tahoe-abi.json> <pear-raw.json>".into());
    };
    let read = |p: &str| -> Result<Value, String> {
        serde_json::from_slice(&fs::read(p).map_err(|e| e.to_string())?).map_err(|e| e.to_string())
    };
    let spec = read(s)?;
    let rows = compare(
        spec.as_array()
            .ok_or("selector manifest must be an array")?,
        &read(a)?,
        &read(b)?,
    )?;
    serde_json::to_writer_pretty(io::stdout().lock(), &rows).map_err(|e| e.to_string())
}
fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("compare-raw: {e}");
            ExitCode::FAILURE
        }
    }
}
#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn matches_one_category_but_preserves_alternatives() {
        let spec = vec![json!({"class":"C","side":"-","selector":"run"})];
        let a = json!({"classes":{"C":{"instance_size":8,"ivars":[],"instance":{"methods":[{"selector":"run","types":"v16@0:8"}]}}}});
        let b = json!({"classes":{"C":{"instance_size":8,"ivars":[]}},"methods":[{"class":"C","side":"-","selector":"run","types":"v16@0:8","source":"Cat"},{"class":"C","side":"-","selector":"run","types":"i16@0:8","source":"Other"}],"unresolved_external_categories":1});
        let result = compare(&spec, &a, &b).unwrap();
        assert_eq!(result["methods"][0]["status"], "matching_encoding");
        assert_eq!(
            result["methods"][0]["target_encodings"]
                .as_array()
                .unwrap()
                .len(),
            2
        );
        assert_eq!(result["unresolved_external_categories"], 1);
    }

    #[test]
    fn reports_exact_class_size_and_ivar_layout_status() {
        let spec = vec![];
        let reference = json!({"classes":{"C":{"superclass":"NSObject","instance_start":8,"instance_size":16,"ivars":[
            {"name":"_value","type":"i","offset":8,"size":4}
        ]}}});
        let target = json!({"classes":{"C":{"superclass":"NSObject","instance_start":8,"instance_size":16,"ivars":[
            {"name":"_value","type":"i","offset":8,"size":4}
        ]}},"methods":[],"unresolved_external_categories":0});
        let result = compare(&spec, &reference, &target).unwrap();
        assert_eq!(result["classes"][0]["status"], "matching_abi_layout");
        assert_eq!(result["summary"]["matching_class_layouts"], 1);
        assert_eq!(result["summary"]["matching_method_encodings"], 0);

        let changed = json!({"classes":{"C":{"superclass":"NSObject","instance_start":8,"instance_size":24,"ivars":[
            {"name":"_value","type":"i","offset":16,"size":4}
        ]}},"methods":[],"unresolved_external_categories":0});
        let result = compare(&spec, &reference, &changed).unwrap();
        assert_eq!(result["classes"][0]["status"], "different_memory_layout");
        assert_eq!(result["summary"]["different_class_layouts"], 1);
    }

    #[test]
    fn reports_reference_classes_missing_from_the_target() {
        let reference = json!({"classes":{"C":{"superclass":"NSObject","instance_start":8,"instance_size":8,"ivars":[]}}});
        let target = json!({"classes":{},"methods":[],"unresolved_external_categories":0});
        let result = compare(&[], &reference, &target).unwrap();
        assert_eq!(result["classes"][0]["status"], "target_class_missing");
        assert_eq!(result["summary"]["class_layouts_compared"], 1);
        assert_eq!(result["summary"]["different_class_layouts"], 1);
    }
}
