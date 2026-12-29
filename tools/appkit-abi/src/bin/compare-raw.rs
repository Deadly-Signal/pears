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
    Ok(
        json!({"methods":rows,"unresolved_external_categories":pear["unresolved_external_categories"]}),
    )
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
        let a = json!({"classes":{"C":{"instance":{"methods":[{"selector":"run","types":"v16@0:8"}]}}}});
        let b = json!({"methods":[{"class":"C","side":"-","selector":"run","types":"v16@0:8","source":"Cat"},{"class":"C","side":"-","selector":"run","types":"i16@0:8","source":"Other"}],"unresolved_external_categories":1});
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
}
