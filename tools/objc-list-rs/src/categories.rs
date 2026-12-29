// SPDX-License-Identifier: MIT
//! Cache-aware decoding of static Objective-C category records.
use crate::{
    cache::Cache,
    macho::Image,
    methods, properties, protocols,
    symbols::{ClassSymbols, CLASS_PREFIX},
};
use serde_json::{json, Value};
use std::collections::HashMap;

fn hex(address: u64) -> String {
    format!("{address:#x}")
}
pub(super) fn image_info(image: &Image<'_>) -> Result<Value, String> {
    let matches: Vec<_> = image
        .sections
        .iter()
        .filter(|section| {
            section.segment.starts_with("__DATA") && section.name == "__objc_imageinfo"
        })
        .collect();
    if matches.len() != 1 || matches[0].size < 8 {
        return Err("expected one valid __objc_imageinfo section".into());
    }
    let version = image.u32(matches[0].address)?;
    let flags = image.u32(
        matches[0]
            .address
            .checked_add(4)
            .ok_or("address overflow")?,
    )?;
    if version != 0 {
        return Err(format!(
            "unsupported Objective-C image info version {version}"
        ));
    }
    Ok(json!({
        "version": version,
        "flags": flags,
        "has_category_class_properties": flags & 0x40 != 0,
        "dyld_categories_optimized": flags & 1 != 0
    }))
}
pub(super) fn section_categories(
    image: &Image<'_>,
) -> Result<Vec<(u64, &'static str, Vec<String>)>, String> {
    let mut records: Vec<(u64, &'static str, Vec<String>)> = Vec::new();
    let mut indices = HashMap::new();
    for section in &image.sections {
        if !section.segment.starts_with("__DATA") {
            continue;
        }
        let kind = match section.name.as_str() {
            "__objc_catlist" | "__objc_nlcatlist" => "objc",
            "__objc_catlist2" => "swift_stub",
            _ => continue,
        };
        if section.size % 8 != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        let count = usize::try_from(section.size / 8).map_err(|_| "category section too large")?;
        for index in 0..count {
            let offset = (index as u64).checked_mul(8).ok_or("section overflow")?;
            let address = image.u64(
                section
                    .address
                    .checked_add(offset)
                    .ok_or("section overflow")?,
            )?;
            if address == 0 {
                return Err(format!("null category pointer in {}", section.name));
            }
            let index = *indices.entry((address, kind)).or_insert_with(|| {
                records.push((address, kind, Vec::new()));
                records.len() - 1
            });
            records[index]
                .2
                .push(format!("{},{}", section.segment, section.name));
        }
    }
    Ok(records)
}
fn cache_string(cache: &Cache, address: u64) -> Result<Value, String> {
    match cache.string_bytes(address)? {
        None => Ok(Value::Null),
        Some(bytes) => Ok(json!(crate::json_text::decode(&bytes))),
    }
}
pub(crate) fn class_reference(
    cache: &Cache,
    address: u64,
    kind: &str,
    symbols: &ClassSymbols,
) -> Result<Value, String> {
    if address == 0 {
        return Ok(json!({"address": null, "name": null, "kind": kind}));
    }
    if kind == "swift_stub" {
        let marker = u64::from_le_bytes(cache.read(address, 8)?.try_into().unwrap());
        if !(1..=15).contains(&marker) {
            return Ok(json!({
                "address": hex(address), "name": null, "kind": kind,
                "name_resolution": "not_a_stub_marker", "stub_marker": marker
            }));
        }
        let initializer = cache.pointer(address.checked_add(8).ok_or("address overflow")?)?;
        let matches: Vec<_> = symbols.get(&address).into_iter().flatten().collect();
        let (name, reason) = match matches.as_slice() {
            [] => (None, "no_matching_objc_class_symbol"),
            [symbol] => (symbol.strip_prefix(CLASS_PREFIX), "objc_class_symbol"),
            _ => (None, "ambiguous_symbols"),
        };
        return Ok(json!({
            "address": hex(address), "name": name, "kind": kind,
            "name_resolution": reason, "symbols": matches,
            "stub_marker": marker, "initializer_address": (initializer != 0).then(|| hex(initializer)),
            "swift_type": crate::swift_stub::descriptor_name(cache, initializer)
        }));
    }
    Ok(json!({"address": hex(address), "name": objc_class_name(cache, address)?, "kind": kind}))
}

pub(crate) fn objc_class_name(cache: &Cache, address: u64) -> Result<Option<String>, String> {
    if address == 0 {
        return Ok(None);
    }
    let data = cache.pointer(address.checked_add(32).ok_or("address overflow")?)?;
    let ro = data & 0x0000_7fff_ffff_fff8;
    if ro == 0 {
        return Err(format!("null class data at {address:#x}"));
    }
    let name = cache.pointer(ro.checked_add(24).ok_or("address overflow")?)?;
    Ok(cache
        .string_bytes(name)?
        .as_deref()
        .map(crate::json_text::decode))
}
pub(super) fn category_record(
    cache: &Cache,
    address: u64,
    has_class_properties: bool,
    kind: &str,
    symbols: &ClassSymbols,
) -> Result<Value, String> {
    if kind != "objc" && kind != "swift_stub" {
        return Err(format!("unknown category target kind {kind}"));
    }
    cache.read(address, if has_class_properties { 56 } else { 48 })?;
    let mut fields = [0u64; 7];
    for (index, field) in fields.iter_mut().take(6).enumerate() {
        *field = cache.pointer(
            address
                .checked_add(index as u64 * 8)
                .ok_or("address overflow")?,
        )?;
    }
    if has_class_properties {
        fields[6] = cache.pointer(address.checked_add(48).ok_or("address overflow")?)?;
    }
    let mut result = json!({
        "address": hex(address),
        "name": cache_string(cache, fields[0])?,
        "class": class_reference(cache, fields[1], kind, symbols)?,
        "protocols": protocols::references(cache, fields[4])?,
        "instance_properties": properties::decode(cache, fields[5])?,
        "class_properties": if has_class_properties { properties::decode(cache, fields[6])? } else { Value::Null }
    });
    result["instance_methods"] = methods::decode(cache, fields[2], true)?;
    result["class_methods"] = methods::decode(cache, fields[3], true)?;
    Ok(result)
}

fn intended_target(symbols: &ClassSymbols, address: u64, name: &str) -> Option<Value> {
    let mut matches = symbols.get(&address)?.iter().filter_map(|symbol| {
        let (class, category) = symbol
            .strip_prefix(crate::symbols::CATEGORY_PREFIX)?
            .split_once("_$_")?;
        (!class.is_empty() && category == name).then_some((class, symbol))
    });
    let (class, symbol) = matches.next()?;
    if matches.next().is_some() {
        return None;
    }
    Some(json!({"name":class,"source":"objc_category_symbol","symbol":symbol}))
}

/// Decode category records and annotate null class pointers with local symbol evidence.
pub fn decode(
    image: &Image<'_>,
    cache: &Cache,
    symbols: &ClassSymbols,
    category_symbols: &ClassSymbols,
) -> Result<Value, String> {
    let info = image_info(image)?;
    let records = section_categories(image)?;
    let has_class_properties = info["has_category_class_properties"]
        .as_bool()
        .unwrap_or(false);
    let mut categories = Vec::with_capacity(records.len());
    for (address, kind, sections) in records {
        let mut record = category_record(cache, address, has_class_properties, kind, symbols)?;
        if record["class"]["address"].is_null() {
            if let Some(hint) = record["name"]
                .as_str()
                .and_then(|name| intended_target(category_symbols, address, name))
            {
                record["intended_class_target"] = hint;
            }
        }
        record["sections"] = json!(sections);
        categories.push(record);
    }
    let mut result = json!({"image_info": info, "category_count": categories.len()});
    result["categories"] = Value::Array(categories);
    Ok(result)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn category_hints_require_exact_unambiguous_evidence() {
        let mut symbols =
            ClassSymbols::from([(1, ["__OBJC_$_CATEGORY_A_$_Demo".to_owned()].into())]);
        assert_eq!(intended_target(&symbols, 1, "Demo").unwrap()["name"], "A");
        assert!(intended_target(&symbols, 2, "Demo").is_none());
        assert!(intended_target(&symbols, 1, "Dem").is_none());
        symbols
            .get_mut(&1)
            .unwrap()
            .insert("__OBJC_$_CATEGORY_B_$_Demo".into());
        assert!(intended_target(&symbols, 1, "Demo").is_none());
    }
}
