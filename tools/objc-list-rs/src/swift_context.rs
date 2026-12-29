// SPDX-License-Identifier: MIT
//! Bounded Swift context-descriptor decoding (without demangling).
//!
//! Implements the module, nominal, extension, and anonymous layouts described
//! by the Swift ABI. All relative references are checked before being followed.

use crate::{cache::Cache, swift_symbolic};
use serde_json::{json, Value};

const KIND_MASK: u32 = 0x1f;
const RESERVED_FLAGS_MASK: u32 = 0xff00;
const HAS_INVERTIBLE_PROTOCOLS: u32 = 0x20;
const UNIQUE_FLAG: u32 = 0x40;
const GENERIC_FLAG: u32 = 0x80;
const MAX_TRAILING_BYTES: usize = 16 * 1024 * 1024;
const MAX_MANGLED_NAME_BYTES: usize = 4096;

fn add_rel(base: u64, displacement: i64) -> Result<u64, String> {
    if displacement >= 0 {
        base.checked_add(displacement as u64)
            .ok_or_else(|| "relative address overflow".into())
    } else {
        base.checked_sub(displacement.unsigned_abs())
            .ok_or_else(|| "relative address underflow".into())
    }
}

fn read(cache: &Cache, address: u64, size: usize, label: &str) -> Result<Vec<u8>, String> {
    address
        .checked_add(size as u64)
        .ok_or_else(|| format!("invalid Swift {label} address"))?;
    cache
        .read(address, size)
        .map_err(|_| format!("unmapped Swift {label}"))
}

fn u16_at(cache: &Cache, address: u64, label: &str) -> Result<u16, String> {
    Ok(u16::from_le_bytes(
        read(cache, address, 2, label)?
            .try_into()
            .map_err(|_| format!("short Swift {label}"))?,
    ))
}
fn u32_at(cache: &Cache, address: u64, label: &str) -> Result<u32, String> {
    Ok(u32::from_le_bytes(
        read(cache, address, 4, label)?
            .try_into()
            .map_err(|_| format!("short Swift {label}"))?,
    ))
}
fn i32_at(cache: &Cache, address: u64, label: &str) -> Result<i32, String> {
    Ok(i32::from_le_bytes(
        read(cache, address, 4, label)?
            .try_into()
            .map_err(|_| format!("short Swift {label}"))?,
    ))
}
fn align(address: u64, base: u64, alignment: u64) -> Result<u64, String> {
    let offset = address
        .checked_sub(base)
        .ok_or("invalid Swift trailing address")?;
    base.checked_add(
        offset
            .checked_add(alignment - 1)
            .ok_or("Swift alignment overflow")?
            & !(alignment - 1),
    )
    .ok_or_else(|| "Swift alignment overflow".into())
}
fn bytes(cache: &Cache, address: u64, size: usize, label: &str) -> Result<(), String> {
    if size > MAX_TRAILING_BYTES {
        return Err(format!("oversized Swift {label}"));
    }
    read(cache, address, size, label).map(|_| ())
}
fn relative_string(
    cache: &Cache,
    field: u64,
    rel: i32,
    label: &str,
    missing: &str,
    empty: &str,
) -> Result<String, String> {
    if rel == 0 {
        return Err(missing.into());
    }
    let target = add_rel(field, rel as i64)?;
    if target == 0 {
        return Err(format!("invalid Swift {label} name address"));
    }
    let value = cache
        .string_bytes(target)?
        .ok_or_else(|| format!("unmapped Swift {label} name"))?;
    if value.is_empty() {
        return Err(empty.into());
    }
    Ok(crate::json_text::decode(&value))
}

fn mangled_name(cache: &Cache, address: u64, label: &str) -> Result<Value, String> {
    if address == 0 {
        return Err(format!("invalid Swift {label} mangled name address"));
    }
    let decoded = swift_symbolic::decode(cache, address, MAX_MANGLED_NAME_BYTES, 8)?;
    if decoded["status"] != "terminated" {
        return Err(format!("unmapped Swift {label} mangled name"));
    }
    let raw_hex = decoded["raw_hex"]
        .as_str()
        .ok_or("invalid symbolic-name result")?;
    if raw_hex.is_empty() {
        return Err(format!("empty Swift {label} mangled name"));
    }
    let symbolic = decoded["has_symbolic_references"]
        .as_bool()
        .or_else(|| decoded["references"].as_array().map(|r| !r.is_empty()))
        .unwrap_or(false);
    let text = if symbolic {
        None
    } else {
        let raw = (0..raw_hex.len())
            .step_by(2)
            .map(|i| u8::from_str_radix(&raw_hex[i..i + 2], 16))
            .collect::<Result<Vec<_>, _>>()
            .map_err(|_| "invalid symbolic-name hex")?;
        std::str::from_utf8(&raw)
            .ok()
            .map(|_| crate::json_text::decode(&raw))
    };
    Ok(
        json!({"address":format!("0x{address:x}"), "raw_hex":raw_hex,
        "mangled_text":text, "has_symbolic_references":symbolic, "status":"terminated"}),
    )
}

fn generic_trailing(
    cache: &Cache,
    base: u64,
    header: u64,
    label: &str,
) -> Result<(Value, u64), String> {
    let params = u16_at(cache, header, label)?;
    let requirements = u16_at(cache, header + 2, label)?;
    let key_args = u16_at(cache, header + 4, label)?;
    let flags = u16_at(cache, header + 6, label)?;
    if flags & !7 != 0 {
        return Err(format!("unsupported Swift {label} generic flags"));
    }
    let mut cursor = header
        .checked_add(8)
        .ok_or("Swift generic address overflow")?;
    bytes(cache, cursor, params as usize, label)?;
    cursor += params as u64;
    cursor = align(cursor, base, 4)?;
    let req_size = (requirements as usize)
        .checked_mul(12)
        .ok_or("Swift requirements overflow")?;
    bytes(cache, cursor, req_size, label)?;
    cursor += req_size as u64;
    if flags & 1 != 0 {
        let count = u16_at(cache, cursor, label)? as usize;
        cursor += 4;
        let size = count.checked_mul(8).ok_or("Swift pack size overflow")?;
        bytes(cache, cursor, size, label)?;
        cursor += size as u64;
    }
    if flags & 2 != 0 {
        let bits = u16_at(cache, cursor, label)?;
        cursor += 2;
        let count = bits.count_ones() as usize;
        let raw = read(cache, cursor, count * 2, label)?;
        let counts: Vec<u16> = raw
            .chunks_exact(2)
            .map(|v| u16::from_le_bytes([v[0], v[1]]))
            .collect();
        if counts.windows(2).any(|w| w[0] > w[1]) {
            return Err("decreasing Swift conditional requirement counts".into());
        }
        cursor += (count * 2) as u64;
        cursor = align(cursor, base, 4)?;
        let size = counts.last().copied().unwrap_or(0) as usize * 12;
        bytes(cache, cursor, size, label)?;
        cursor += size as u64;
    }
    if flags & 4 != 0 {
        let values = u32_at(cache, cursor, label)? as usize;
        cursor += 4;
        let size = values
            .checked_mul(4)
            .ok_or("Swift generic values overflow")?;
        bytes(cache, cursor, size, label)?;
        cursor += size as u64;
    }
    Ok((
        json!({"address":format!("0x{header:x}"),"parameter_count":params,
        "requirement_count":requirements,"key_argument_count":key_args,
        "flags":format!("0x{flags:x}"),"trailing_end":format!("0x{cursor:x}")}),
        cursor,
    ))
}

fn resolve_parent(
    cache: &Cache,
    descriptor: u64,
    raw: i32,
    missing: &str,
) -> Result<(u64, bool), String> {
    if raw == 0 {
        return Err(missing.into());
    }
    let field = descriptor
        .checked_add(4)
        .ok_or("Swift parent address overflow")?;
    let encoded = raw as u32;
    let location = add_rel(field, (encoded & !1) as i32 as i64)?;
    if encoded & 1 != 0 {
        let parent = cache.pointer(location)?;
        if parent == 0 {
            return Err("null indirect Swift context parent".into());
        }
        Ok((parent, true))
    } else if location == 0 {
        Err("invalid Swift context parent address".into())
    } else {
        Ok((location, false))
    }
}

fn decode_chain(cache: &Cache, address: u64, nominal_only: bool) -> Result<Value, String> {
    if address == 0 {
        return Err("missing Swift context".into());
    }
    let mut current = address;
    let mut seen = Vec::new();
    let mut parts = Vec::<Value>::new();
    loop {
        if seen.contains(&current) {
            return Err("cyclic Swift context parent".into());
        }
        seen.push(current);
        let flags = u32_at(cache, current, "context descriptor")?;
        let parent_raw = i32_at(cache, current + 4, "context descriptor")?;
        if flags & RESERVED_FLAGS_MASK != 0 {
            return Err("unsupported Swift context version/reserved flags".into());
        }
        let kind_raw = flags & KIND_MASK;
        let kind = match kind_raw {
            0 => "module",
            1 => "extension",
            2 => "anonymous",
            16 => "class",
            17 => "struct",
            18 => "enum",
            _ => return Err("unsupported Swift context kind".into()),
        };
        if nominal_only && !matches!(kind_raw, 0 | 16 | 17 | 18) {
            return Err("unsupported Swift context kind or flags".into());
        }
        let generic = flags & GENERIC_FLAG != 0;
        let kind_flags = flags >> 16;
        let mut part = json!({"address":format!("0x{current:x}"),"kind":kind,"name":null,
            "generic":generic,"flags":format!("0x{flags:x}"),"unique":flags&UNIQUE_FLAG!=0,
            "parent_address":null,"parent_indirect":false});
        if kind_raw == 0 || matches!(kind_raw, 16 | 17 | 18) {
            if kind_raw == 0
                && (parent_raw != 0
                    || generic
                    || kind_flags != 0
                    || flags & HAS_INVERTIBLE_PROTOCOLS != 0)
            {
                return Err("invalid Swift module context".into());
            }
            let rel = i32_at(cache, current + 8, "context name pointer")?;
            let name = relative_string(
                cache,
                current + 8,
                rel,
                if kind_raw == 0 { "module" } else { "context" },
                "missing Swift context name",
                "empty Swift context name",
            )?;
            part["name"] = json!(name);
            if kind_raw != 0 {
                let (parent, indirect) =
                    resolve_parent(cache, current, parent_raw, "Swift type missing parent")?;
                part["parent_address"] = json!(format!("0x{parent:x}"));
                part["parent_indirect"] = json!(indirect);
                parts.push(part);
                current = parent;
                continue;
            }
            parts.push(part);
            break;
        }
        if kind_raw == 1 {
            if kind_flags != 0 || flags & HAS_INVERTIBLE_PROTOCOLS != 0 {
                return Err("unsupported Swift extension flags".into());
            }
            let rel = i32_at(cache, current + 8, "extension extended context pointer")?;
            if rel == 0 {
                return Err("missing Swift extension extended context".into());
            }
            let extended = add_rel(current + 8, rel as i64)?;
            part["extended_context"] = mangled_name(cache, extended, "extension extended context")?;
            let (parent, indirect) =
                resolve_parent(cache, current, parent_raw, "Swift extension missing parent")?;
            part["parent_address"] = json!(format!("0x{parent:x}"));
            part["parent_indirect"] = json!(indirect);
            part["generic_header"] = Value::Null;
            if generic {
                part["generic_header"] =
                    generic_trailing(cache, current, current + 12, "extension")?.0;
            }
            parts.push(part);
            current = parent;
            continue;
        }
        if kind_flags & !1 != 0 || flags & HAS_INVERTIBLE_PROTOCOLS != 0 {
            return Err("unsupported Swift anonymous context flags".into());
        }
        let has_name = kind_flags & 1 != 0;
        part["has_mangled_name"] = json!(has_name);
        part["mangled_context_name"] = Value::Null;
        part["generic_header"] = Value::Null;
        let mut cursor = current + 8;
        if generic {
            let (header, end) = generic_trailing(cache, current, cursor, "anonymous context")?;
            part["generic_header"] = header;
            cursor = end;
        }
        if has_name {
            let field = align(cursor, current, 4)?;
            let rel = i32_at(cache, field, "anonymous mangled name pointer")?;
            if rel == 0 {
                return Err("missing Swift anonymous mangled context name".into());
            }
            part["mangled_context_name"] =
                mangled_name(cache, add_rel(field, rel as i64)?, "anonymous context")?;
        }
        let (parent, indirect) = resolve_parent(
            cache,
            current,
            parent_raw,
            "Swift anonymous context missing parent",
        )?;
        part["parent_address"] = json!(format!("0x{parent:x}"));
        part["parent_indirect"] = json!(indirect);
        parts.push(part);
        current = parent;
    }
    parts.reverse();
    if parts.first().and_then(|p| p["kind"].as_str()) != Some("module") {
        return Err("Swift context chain missing module".into());
    }
    for i in 0..parts.len() {
        if parts[i]["kind"] == "extension" && (i == 0 || parts[i - 1]["kind"] != "module") {
            return Err("Swift extension parent must be module".into());
        }
    }
    let nominal = parts.iter().all(|p| {
        matches!(
            p["kind"].as_str(),
            Some("module" | "class" | "struct" | "enum")
        )
    });
    let qualified = if nominal {
        Some(
            parts
                .iter()
                .map(|p| p["name"].as_str().unwrap_or(""))
                .collect::<Vec<_>>()
                .join("."),
        )
    } else {
        None
    };
    let generic_context = parts.iter().any(|p| p["generic"] == true);
    Ok(
        json!({"address":format!("0x{address:x}"),"kind":parts.last().unwrap()["kind"],
        "nominal":nominal,"qualified_name":qualified,"generic_context":generic_context,"contexts":parts}),
    )
}

/// Decode a supported Swift context chain from its leaf descriptor.
pub fn context_chain(cache: &Cache, address: u64) -> Result<Value, String> {
    decode_chain(cache, address, false)
}

/// Return only module-qualified nominal components.
pub fn nominal_context(cache: &Cache, address: u64) -> Result<Value, String> {
    let result = decode_chain(cache, address, true)?;
    let contexts = result["contexts"]
        .as_array()
        .ok_or("invalid Swift contexts")?;
    Ok(
        json!({"qualified_name":result["qualified_name"],"generic_context":result["generic_context"],
        "contexts":contexts.iter().map(|p|json!({"address":p["address"],"kind":p["kind"],"name":p["name"],"generic":p["generic"]})).collect::<Vec<_>>()}),
    )
}
/// Decode a chain whose leaf is an extension.
pub fn extension_context(cache: &Cache, address: u64) -> Result<Value, String> {
    let result = decode_chain(cache, address, false)?;
    if result["kind"] != "extension" {
        return Err("not a Swift extension context".into());
    }
    Ok(result)
}
/// Decode a chain whose leaf is anonymous.
pub fn anonymous_context(cache: &Cache, address: u64) -> Result<Value, String> {
    let result = decode_chain(cache, address, false)?;
    if result["kind"] != "anonymous" {
        return Err("not a Swift anonymous context".into());
    }
    Ok(result)
}
