// SPDX-License-Identifier: MIT
//! Compare selected ipsw class-dump declarations, not runtime dispatch.
use serde_json::{json, Value};
use std::{collections::BTreeMap, env, fs, io, process::ExitCode};

type Key = (String, char, String);
fn declaration(line: &str) -> Option<(char, String, Vec<String>)> {
    let mut chars = line.chars().peekable();
    let side = chars.next()?;
    if side != '+' && side != '-' {
        return None;
    }
    let mut types = Vec::new();
    let mut selector = String::new();
    while let Some(c) = chars.next() {
        if c == '(' {
            let mut depth = 1;
            let mut ty = String::new();
            for c in chars.by_ref() {
                match c {
                    '(' => depth += 1,
                    ')' => {
                        depth -= 1;
                        if depth == 0 {
                            break;
                        }
                    }
                    _ => {}
                }
                ty.push(c);
            }
            if depth != 0 {
                return None;
            }
            types.push(ty.split_whitespace().collect::<Vec<_>>().join(" "));
            // After a parameter type, skip its name, not the next selector piece.
            if types.len() > 1 {
                while chars
                    .peek()
                    .is_some_and(|c| c.is_ascii_alphanumeric() || *c == '_')
                {
                    chars.next();
                }
            }
        } else if c.is_ascii_alphabetic() || c == '_' {
            let mut word = String::from(c);
            while chars
                .peek()
                .is_some_and(|c| c.is_ascii_alphanumeric() || *c == '_')
            {
                word.push(chars.next()?);
            }
            if chars.peek() == Some(&':') {
                chars.next();
                selector.push_str(&word);
                selector.push(':');
            } else if types.len() == 1 {
                selector.push_str(&word);
            }
        }
    }
    if selector.is_empty() || types.is_empty() || !line.ends_with(';') {
        None
    } else {
        Some((side, selector, types))
    }
}

fn inventory(text: &str) -> BTreeMap<Key, Vec<Vec<String>>> {
    let mut class = String::new();
    let mut result: BTreeMap<Key, Vec<Vec<String>>> = BTreeMap::new();
    for line in text.lines() {
        let line = line.trim();
        if let Some(rest) = line.strip_prefix("@interface ") {
            class = rest
                .split(|c: char| c.is_whitespace() || c == ':' || c == '(')
                .next()
                .unwrap_or("")
                .to_owned();
        } else if line == "@end" {
            class.clear();
        } else if !class.is_empty() {
            if let Some((side, selector, types)) = declaration(line) {
                let entries = result.entry((class.clone(), side, selector)).or_default();
                if !entries.contains(&types) {
                    entries.push(types);
                }
            }
        }
    }
    result
}

fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    let [manifest, reference, target] = args.as_slice() else {
        return Err(
            "usage: signature-check <selectors.json> <tahoe-ipsw-dump> <pear-ipsw-dump>".into(),
        );
    };
    let read = |p: &str| fs::read_to_string(p).map_err(|e| format!("{p}: {e}"));
    let spec: Vec<Value> = serde_json::from_str(&read(manifest)?).map_err(|e| format!("{e}"))?;
    if spec.is_empty() {
        return Err("empty selector manifest".into());
    }
    let reference = inventory(&read(reference)?);
    let target = inventory(&read(target)?);
    let mut rows = Vec::new();
    for item in spec {
        let text = |k| item[k].as_str().ok_or_else(|| format!("missing {k}"));
        let (class, side, selector) = (text("class")?, text("side")?, text("selector")?);
        let side = match side {
            "+" => '+',
            "-" => '-',
            _ => return Err("invalid method side".into()),
        };
        let key = (class.to_owned(), side, selector.to_owned());
        let a = reference.get(&key).cloned().unwrap_or_default();
        let b = target.get(&key).cloned().unwrap_or_default();
        let status = if a.is_empty() {
            "reference_not_found"
        } else if b.is_empty() {
            "target_not_found"
        } else if a.iter().any(|v| b.contains(v)) {
            "matching_declaration"
        } else {
            "different_declaration"
        };
        rows.push(
            json!({"class":class,"side":side.to_string(),"selector":selector,
            "reference_types":a,"target_types":b,"status":status}),
        );
    }
    serde_json::to_writer_pretty(io::stdout().lock(), &rows).map_err(|e| e.to_string())
}
fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("signature-check: {e}");
            ExitCode::FAILURE
        }
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn parses_nested_structs_and_multi_argument_selectors() {
        let (_, selector, types) = declaration(
            "- (id)initWithRect:(struct CGRect { int a; })rect style:(unsigned long long)value;",
        )
        .unwrap();
        assert_eq!(selector, "initWithRect:style:");
        assert_eq!(
            types,
            vec!["id", "struct CGRect { int a; }", "unsigned long long"]
        );
        assert_eq!(
            declaration("+ (id)sharedApplication;").unwrap().1,
            "sharedApplication"
        );
        assert!(declaration("- (void)broken").is_none());
    }
    #[test]
    fn keeps_multiple_category_declarations() {
        let result = inventory("@interface Example : NSObject\n- (int)value;\n@end\n@interface Example (Category)\n- (long long)value;\n@end\n");
        assert_eq!(result[&("Example".into(), '-', "value".into())].len(), 2);
    }

    #[test]
    fn detects_distinct_argument_types() {
        let first = declaration("- (void)setValue:(int)value;").unwrap();
        let second = declaration("- (void)setValue:(double)other;").unwrap();
        assert_eq!(first.1, second.1);
        assert_ne!(first.2, second.2);
    }
}
