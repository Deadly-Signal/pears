// SPDX-License-Identifier: MIT
//! Decode standalone Objective-C Swift stub-list entries from an extracted image.

use crate::{cache::Cache, macho::Image, symbols::ClassSymbols};
use serde_json::{json, Map, Value};
use std::collections::BTreeMap;

/// Return unique stub addresses and every section slot that references them.
pub(super) fn section_stubs(image: &Image<'_>) -> Result<BTreeMap<u64, Vec<Value>>, String> {
    let mut stubs: BTreeMap<u64, Vec<Value>> = BTreeMap::new();
    for section in &image.sections {
        if !section.segment.starts_with("__DATA") || section.name != "__objc_stublist" {
            continue;
        }
        if section.size % 8 != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        for index in 0..section.size / 8 {
            let slot = section
                .address
                .checked_add(index.checked_mul(8).ok_or("stub-list offset overflow")?)
                .ok_or("stub-list address overflow")?;
            let address = image.u64(slot)?;
            if address == 0 {
                return Err(format!("null stub-list pointer at {slot:#x}"));
            }
            stubs.entry(address).or_default().push(json!({
                "section": format!("{},{}", section.segment, section.name),
                "slot_address": format!("0x{slot:x}")
            }));
        }
    }
    Ok(stubs)
}

/// Decode all unique stubs and retain every section slot that references them.
///
/// The object is keyed by the stub's hexadecimal address, matching the Python
/// `stub_sections` representation. Each value includes the originating slots,
/// the resolved Objective-C class reference, and Swift descriptor details.
pub fn decode(image: &Image<'_>, cache: &Cache, symbols: &ClassSymbols) -> Result<Value, String> {
    let stubs = section_stubs(image)?;

    let mut result = Map::new();
    for (address, slots) in stubs {
        let mut metadata =
            crate::categories::class_reference(cache, address, "swift_stub", symbols)?;
        let initializer = metadata
            .get("initializer_address")
            .and_then(Value::as_str)
            .and_then(|value| u64::from_str_radix(value.strip_prefix("0x")?, 16).ok())
            .unwrap_or(0);
        if let Some(object) = metadata.as_object_mut() {
            object.insert("slots".into(), Value::Array(slots));
            object.insert(
                "descriptor_details".into(),
                crate::swift_stub::descriptor_details(cache, initializer),
            );
        }
        result.insert(format!("0x{address:x}"), metadata);
    }
    Ok(Value::Object(result))
}
