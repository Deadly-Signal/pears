// SPDX-License-Identifier: MIT
//! Bounded scanner and conservative context-header validation for Swift
//! symbolic mangled-name references. Referents are never executed.

use crate::cache::Cache;
use serde_json::{json, Value};

fn hex(value: u64) -> String {
    format!("0x{value:x}")
}

// Only plain length-prefixed ASCII identifiers, within the 4096-byte context
// scan bound. Word substitutions and punycode start with a zero.
fn take_identifier(text: &str) -> Option<(&str, &str)> {
    if text.starts_with('0') {
        return None;
    }
    let digit_count = text.bytes().take_while(u8::is_ascii_digit).count();
    if digit_count > 4 {
        return None;
    }
    let length: usize = text[..digit_count].parse().ok()?;
    let end = digit_count + length;
    let identifier = text.get(digit_count..end)?;
    let mut bytes = identifier.bytes();
    let first = bytes.next()?;
    if (first.is_ascii_alphabetic() || first == b'_')
        && bytes.all(|byte| byte.is_ascii_alphanumeric() || byte == b'_')
    {
        return Some((identifier, &text[end..]));
    }
    None
}

/// Extract naming evidence from two complete Tahoe textual class forms.
pub fn textual_class_context(context: &Value) -> Option<Value> {
    let (field, prefix) = match context["kind"].as_str()? {
        "extension" => ("extended_context", "So"),
        "anonymous" => ("mangled_context_name", "$s"),
        _ => return None,
    };
    let name = &context[field];
    if name["status"] != "terminated" || name["has_symbolic_references"] != false {
        return None;
    }
    let text = name["mangled_text"].as_str()?;
    let (identifier, tail) = take_identifier(text.strip_prefix(prefix)?)?;
    let mut evidence = json!({
        "context_descriptor": context["address"],
        "mangled_name": text,
    });
    if prefix == "So" {
        if tail != "C" {
            return None;
        }
        evidence["kind"] = json!("objc_imported_class");
        evidence["class_name"] = json!(identifier);
    } else {
        let (class_name, tail) = take_identifier(tail)?;
        let (discriminator, tail) = take_identifier(tail)?;
        let hash = discriminator.strip_prefix('_')?;
        if tail != "LLC"
            || hash.len() != 32
            || !hash
                .bytes()
                .all(|byte| byte.is_ascii_hexdigit() && !byte.is_ascii_lowercase())
        {
            return None;
        }
        evidence["kind"] = json!("swift_private_class");
        evidence["module"] = json!(identifier);
        evidence["class_name"] = json!(class_name);
        evidence["private_discriminator"] = json!(discriminator);
    }
    Some(evidence)
}

/// Scan symbolic name bytes while preserving incomplete reference payloads.
/// Relative displacements are based at the first payload byte. Neither
/// indirect slots nor computed targets are dereferenced by this function.
pub fn scan(
    cache: &Cache,
    address: u64,
    max_bytes: usize,
    pointer_size: usize,
) -> Result<Value, String> {
    if pointer_size != 4 && pointer_size != 8 {
        return Err("pointer size must be 4 or 8".into());
    }
    if (max_bytes as u128) > (u64::MAX as u128 + 1 - address as u128) {
        return Err("scan range exceeds address space".into());
    }

    let mut raw = Vec::new();
    let mut references = Vec::new();
    let mut status = "limit";
    while raw.len() < max_bytes {
        let current = address
            .checked_add(raw.len() as u64)
            .ok_or("scan address overflow")?;
        let byte = match cache.read(current, 1) {
            Ok(bytes) if bytes.len() == 1 => bytes[0],
            _ => {
                status = "unmapped";
                break;
            }
        };
        if byte == 0 {
            status = "terminated";
            break;
        }
        let offset = raw.len();
        raw.push(byte);
        if byte > 0x1f {
            continue;
        }
        let size = if byte <= 0x17 { 4 } else { pointer_size };
        let mut payload = Vec::new();
        while payload.len() < size && raw.len() < max_bytes {
            let current = address
                .checked_add(raw.len() as u64)
                .ok_or("scan address overflow")?;
            match cache.read(current, 1) {
                Ok(bytes) if bytes.len() == 1 => {
                    payload.push(bytes[0]);
                    raw.push(bytes[0]);
                }
                _ => {
                    status = "unmapped";
                    break;
                }
            }
        }
        let marker_address = address
            .checked_add(offset as u64)
            .ok_or("address overflow")?;
        let payload_address = marker_address.checked_add(1).ok_or("address overflow")?;
        let mut reference = json!({
            "marker": byte,
            "marker_address": hex(marker_address),
            "payload_address": hex(payload_address),
            "payload_size": size,
            "payload_hex": payload.iter().map(|b| format!("{b:02x}")).collect::<String>(),
            "address": Value::Null,
            "status": "truncated"
        });
        if payload.len() != size {
            if status != "unmapped" {
                status = "truncated";
            }
            references.push(reference);
            break;
        }
        if byte <= 0x17 {
            let displacement =
                i32::from_le_bytes(payload[..4].try_into().map_err(|_| "short payload")?);
            let target = payload_address as i128 + displacement as i128;
            reference["displacement"] = json!(displacement);
            if !(0..=u64::MAX as i128).contains(&target) {
                reference["status"] = json!("invalid_address");
            } else {
                reference["address"] = json!(hex(target as u64));
                reference["status"] = json!(if byte == 2 {
                    "slot_address_computed"
                } else if byte == 1 {
                    "address_computed"
                } else {
                    "relative_address_computed"
                });
            }
        } else {
            reference["status"] = json!("absolute_payload_uninterpreted");
        }
        references.push(reference);
    }
    let raw_hex = raw.iter().map(|b| format!("{b:02x}")).collect::<String>();
    Ok(json!({
        "address": hex(address),
        "raw_hex": raw_hex,
        "references": references,
        "status": status
    }))
}

/// Scan a symbolic name and validate only direct/indirect context references.
/// A validated result checks a fixed descriptor header, not its full contents.
pub fn decode(
    cache: &Cache,
    address: u64,
    max_bytes: usize,
    pointer_size: usize,
) -> Result<Value, String> {
    let mut result = scan(cache, address, max_bytes, pointer_size)?;
    let Some(references) = result["references"].as_array_mut() else {
        return Ok(result);
    };
    let kinds = [
        (0, "module"),
        (1, "extension"),
        (2, "anonymous"),
        (3, "protocol"),
        (4, "opaque"),
        (16, "class"),
        (17, "struct"),
        (18, "enum"),
    ];
    for reference in references {
        let marker = reference["marker"].as_u64().unwrap_or(0);
        let Some(text) = reference["address"].as_str() else {
            continue;
        };
        if marker != 1 && marker != 2 {
            continue;
        }
        let mut target = u64::from_str_radix(text.trim_start_matches("0x"), 16)
            .map_err(|_| "invalid computed address")?;
        let mut validation = serde_json::Map::new();
        if marker == 2 {
            match cache.pointer(target) {
                Ok(0) => {
                    validation.insert("status".into(), json!("null_indirect_pointer"));
                    reference["validation"] = Value::Object(validation);
                    continue;
                }
                Ok(value) => target = value,
                Err(_) => {
                    validation.insert("status".into(), json!("unmapped_reference"));
                    reference["validation"] = Value::Object(validation);
                    continue;
                }
            }
        }
        validation.insert("descriptor_address".into(), json!(hex(target)));
        let flags = match cache.read(target, 4) {
            Ok(bytes) if bytes.len() == 4 => {
                u32::from_le_bytes(bytes.try_into().map_err(|_| "short descriptor")?)
            }
            _ => {
                validation.insert("status".into(), json!("unmapped_reference"));
                reference["validation"] = Value::Object(validation);
                continue;
            }
        };
        let kind = flags & 0x1f;
        validation.insert("flags".into(), json!(format!("0x{flags:x}")));
        if flags & 0xff00 != 0 {
            validation.insert("status".into(), json!("unknown_descriptor_version"));
        } else if let Some((_, name)) = kinds.iter().find(|(value, _)| *value == kind) {
            validation.insert("status".into(), json!("validated_context_header"));
            validation.insert("kind".into(), json!(name));
        } else {
            validation.insert("status".into(), json!("unknown_context_kind"));
        }
        reference["validation"] = Value::Object(validation);
    }
    Ok(result)
}
