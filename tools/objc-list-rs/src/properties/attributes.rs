// SPDX-License-Identifier: MIT
//! Total parser for Objective-C property attribute strings.
use serde_json::{json, Value};
use std::collections::BTreeMap;

fn issue(kind: &str, code: &str, message: impl Into<String>) -> Value {
    json!({"kind":kind,"code":code,"message":message.into()})
}

fn empty(raw: Value, message: &str) -> Value {
    json!({"raw":raw,"status":"empty","valid":false,
        "issues":[issue("empty","empty_input",message)],"type_encoding":null,
        "attributes":[],"readonly":false,"copy":false,"retain":false,"nonatomic":false,
        "dynamic":false,"weak":false,"gc_collectable":false,"optional":false,
        "getter":null,"setter":null,"ivar":null,"unknown":[],"duplicates":[]})
}

fn scan(raw: &str) -> (Vec<String>, Vec<Value>) {
    let chars: Vec<char> = raw.chars().collect();
    let (mut tokens, mut issues) = (Vec::new(), Vec::new());
    let (mut start, mut stack) = (0usize, Vec::<(char, usize)>::new());
    let mut quote: Option<(char, usize)> = None;
    let mut i = 0;
    while i < chars.len() {
        let c = chars[i];
        if let Some((q, _)) = quote {
            if c == '\\' {
                if i + 1 == chars.len() {
                    issues.push({
                        let mut v = issue(
                            "truncated",
                            "unterminated_quote",
                            "escaped end of string inside quoted name",
                        );
                        v["position"] = json!(i);
                        v
                    });
                    i += 1;
                } else {
                    i += 2;
                }
                continue;
            }
            if c == q {
                quote = None;
            }
            i += 1;
            continue;
        }
        if c == '"' || c == '\'' {
            quote = Some((c, i));
            i += 1;
            continue;
        }
        if "[{(<".contains(c) {
            stack.push((c, i));
            i += 1;
            continue;
        }
        if "]})>".contains(c) {
            if let Some(&(op, pos)) = stack.last() {
                let expected = match op {
                    '[' => ']',
                    '{' => '}',
                    '(' => ')',
                    '<' => '>',
                    _ => unreachable!(),
                };
                if expected == c {
                    stack.pop();
                } else {
                    let mut v = issue(
                        "malformed",
                        "mismatched_delimiter",
                        format!("delimiter {op:?} at {pos} closed by {c:?} at {i}"),
                    );
                    v["position"] = json!(i);
                    v["opener_position"] = json!(pos);
                    issues.push(v);
                    stack.pop();
                }
            } else {
                let mut v = issue(
                    "malformed",
                    "unexpected_closing_delimiter",
                    format!("unexpected closing delimiter {c:?}"),
                );
                v["position"] = json!(i);
                issues.push(v);
            }
            i += 1;
            continue;
        }
        if c == ',' && stack.is_empty() {
            tokens.push(chars[start..i].iter().collect());
            start = i + 1;
        }
        i += 1;
    }
    if let Some((q, pos)) = quote {
        let mut v = issue(
            "truncated",
            "unterminated_quote",
            format!("unterminated {q:?} quote"),
        );
        v["position"] = json!(pos);
        issues.push(v);
    }
    for (op, pos) in stack {
        let mut v = issue(
            "truncated",
            "unclosed_delimiter",
            format!("unclosed delimiter {op:?}"),
        );
        v["position"] = json!(pos);
        issues.push(v);
    }
    tokens.push(chars[start..].iter().collect());
    (tokens, issues)
}

pub fn parse(raw: Option<&str>) -> Value {
    let Some(raw) = raw else {
        return empty(Value::Null, "property attribute string is None");
    };
    if raw.is_empty() {
        return empty(json!(raw), "property attribute string is empty");
    }
    let (tokens, mut issues) = scan(raw);
    let mut out = json!({"raw":raw,"status":"ok","valid":true,"issues":[],
        "type_encoding":null,"attributes":[],"readonly":false,"copy":false,"retain":false,
        "nonatomic":false,"dynamic":false,"weak":false,"gc_collectable":false,"optional":false,
        "getter":null,"setter":null,"ivar":null,"unknown":[],"duplicates":[]});
    let mut seen: BTreeMap<String, Vec<Value>> = BTreeMap::new();
    let mut first = true;
    for (index, token) in tokens.iter().enumerate() {
        if token.is_empty() || token.trim().is_empty() {
            let (code, msg) = if token.is_empty() {
                ("empty_attribute", "empty attribute between commas")
            } else {
                ("blank_attribute", "whitespace-only attribute")
            };
            let mut v = issue("malformed", code, msg);
            v["index"] = json!(index);
            issues.push(v);
            first = false;
            continue;
        }
        let stripped = token.trim();
        if stripped != token {
            let mut v = issue(
                "malformed",
                "surrounding_whitespace",
                "attribute has surrounding whitespace",
            );
            v["index"] = json!(index);
            issues.push(v);
        }
        let (name, value, kind, quoted_bad) =
            if stripped.starts_with('"') || stripped.starts_with('\'') {
                let q = stripped.chars().next().unwrap();
                let mut end = None;
                let mut escaped = false;
                for (i, c) in stripped.char_indices().skip(1) {
                    if escaped {
                        escaped = false;
                    } else if c == '\\' {
                        escaped = true;
                    } else if c == q {
                        end = Some(i);
                        break;
                    }
                }
                match end {
                    Some(i) => (
                        stripped[1..i].to_owned(),
                        stripped[i + q.len_utf8()..].to_owned(),
                        "unknown",
                        false,
                    ),
                    None => (
                        String::new(),
                        stripped.chars().skip(1).collect(),
                        "unknown",
                        true,
                    ),
                }
            } else {
                let mut ch = stripped.chars();
                let n = ch.next().unwrap().to_string();
                let val: String = ch.collect();
                let k = match n.as_str() {
                    "R" | "C" | "&" | "N" | "D" | "W" | "P" | "?" => "flag",
                    "T" => "type",
                    "G" => "getter",
                    "S" => "setter",
                    "V" => "ivar",
                    _ => "unknown",
                };
                (n, val, k, false)
            };
        let mut rec = json!({"raw":token,"name":if name.is_empty() && quoted_bad {Value::Null}else{json!(name)},
            "value":value,"kind":kind});
        if quoted_bad {
            let mut v = issue(
                "truncated",
                "unterminated_quoted_name",
                "quoted attribute name has no closing quote",
            );
            v["index"] = json!(index);
            issues.push(v);
            rec["raw_value"] = json!(value);
            out["attributes"].as_array_mut().unwrap().push(rec);
            first = false;
            continue;
        }
        if stripped.starts_with('"') || stripped.starts_with('\'') {
            if name.is_empty() {
                let mut v = issue(
                    "malformed",
                    "empty_attribute_name",
                    "quoted attribute name is empty",
                );
                v["index"] = json!(index);
                issues.push(v);
                rec["raw_value"] = json!(value);
                out["attributes"].as_array_mut().unwrap().push(rec);
                first = false;
                continue;
            }
        } else if kind == "flag" && !value.is_empty() {
            let mut v = issue(
                "malformed",
                "unexpected_attribute_value",
                format!("flag attribute {name:?} has trailing value {value:?}"),
            );
            v["index"] = json!(index);
            v["attribute"] = json!(name);
            v["value"] = json!(value);
            issues.push(v);
            rec["kind"] = json!("malformed");
            out["attributes"].as_array_mut().unwrap().push(rec);
            first = false;
            continue;
        } else if ["type", "getter", "setter", "ivar"].contains(&kind) && value.is_empty() {
            let mut v = issue(
                "truncated",
                "missing_attribute_value",
                format!("attribute {name:?} has no value"),
            );
            v["index"] = json!(index);
            v["attribute"] = json!(name);
            issues.push(v);
            out["attributes"].as_array_mut().unwrap().push(rec);
            first = false;
            continue;
        }
        if first && kind != "type" {
            let mut v = issue(
                "malformed",
                "missing_type_attribute",
                "property attribute string does not start with a type (T)",
            );
            v["index"] = json!(index);
            issues.push(v);
        } else if !first && kind == "type" && out["type_encoding"].is_null() {
            let mut v = issue(
                "malformed",
                "type_not_first",
                "type (T) attribute appears after another attribute",
            );
            v["index"] = json!(index);
            issues.push(v);
        }
        out["attributes"].as_array_mut().unwrap().push(rec.clone());
        let records = seen.entry(name.clone()).or_default();
        records.push(rec);
        if records.len() > 1 {
            let mut v = issue(
                "duplicate",
                "duplicate_attribute",
                format!("duplicate attribute {name:?}"),
            );
            v["index"] = json!(index);
            v["attribute"] = json!(name);
            issues.push(v);
        }
        match kind {
            "type" if first => out["type_encoding"] = json!(value),
            "flag" => {
                let field = match name.as_str() {
                    "R" => "readonly",
                    "C" => "copy",
                    "&" => "retain",
                    "N" => "nonatomic",
                    "D" => "dynamic",
                    "W" => "weak",
                    "P" => "gc_collectable",
                    _ => "optional",
                };
                out[field] = json!(true);
            }
            "getter" | "setter" | "ivar" if records.len() == 1 => {
                out[match kind {
                    "getter" => "getter",
                    "setter" => "setter",
                    _ => "ivar",
                }] = json!(value)
            }
            "unknown" => out["unknown"]
                .as_array_mut()
                .unwrap()
                .push(json!({"raw":token,"name":name,"value":value})),
            _ => {}
        }
        first = false;
    }
    for (name, records) in seen.iter().filter(|(_, r)| r.len() > 1) {
        out["duplicates"]
            .as_array_mut()
            .unwrap()
            .push(json!({"name":name,
            "values":records.iter().map(|r|r["value"].clone()).collect::<Vec<_>>(),
            "raw":records.iter().map(|r|r["raw"].clone()).collect::<Vec<_>>()}));
    }
    let status = if issues.iter().any(|v| v["kind"] == "malformed") {
        "malformed"
    } else if issues.iter().any(|v| v["kind"] == "truncated") {
        "truncated"
    } else if issues.iter().any(|v| v["kind"] == "duplicate") {
        "duplicate"
    } else {
        "ok"
    };
    out["status"] = json!(status);
    out["valid"] = json!(status == "ok");
    out["issues"] = Value::Array(issues);
    out
}

#[cfg(test)]
mod tests {
    use super::parse;

    #[test]
    fn ordinary_and_nested_attributes() {
        let value = parse(Some("T@\"NSString\",C,N,V_name"));
        assert_eq!(value["status"], "ok");
        assert_eq!(value["type_encoding"], "@\"NSString\"");
        assert_eq!(value["copy"], true);
        let nested = parse(Some("T^{Foo={Bar=ii}},Gfetch"));
        assert_eq!(nested["status"], "ok");
        assert_eq!(nested["getter"], "fetch");
        assert_eq!(nested["attributes"].as_array().unwrap().len(), 2);
    }

    #[test]
    fn reports_empty_missing_and_duplicate_attributes() {
        assert_eq!(parse(None)["status"], "empty");
        assert_eq!(parse(Some("T@,,N"))["status"], "malformed");
        let duplicate = parse(Some("Ti,R,R"));
        assert_eq!(duplicate["status"], "duplicate");
        assert_eq!(duplicate["duplicates"][0]["name"], "R");
    }
}
