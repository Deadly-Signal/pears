// SPDX-License-Identifier: MIT
//! Survey static Swift stub-list entries across a split dyld cache.

use crate::{cache::Cache, macho, swift_stub};
use serde_json::{json, Map, Value};
use std::collections::BTreeMap;

/// Report non-nominal and unresolved stub entries while retaining read errors.
pub fn decode(cache: &Cache) -> Result<Value, String> {
    let paths = crate::images::paths(cache)?;
    let mut counts: BTreeMap<String, u64> = BTreeMap::new();
    let mut findings = Vec::new();
    let mut errors = Vec::new();

    for (header, names) in &paths {
        let section_data = match cache.read(*header, 32) {
            Ok(data) => data,
            Err(error) => {
                errors.push(json!({
                    "image_address": format!("0x{header:x}"),
                    "paths": names,
                    "error": error
                }));
                continue;
            }
        };
        if section_data.len() < 32 {
            errors.push(json!({
                "image_address": format!("0x{header:x}"),
                "paths": names,
                "error": "truncated Mach-O header"
            }));
            continue;
        }
        let command_bytes = u32::from_le_bytes(section_data[20..24].try_into().unwrap()) as usize;
        let total = match 32usize.checked_add(command_bytes) {
            Some(total) => total,
            None => {
                errors.push(json!({
                    "image_address": format!("0x{header:x}"),
                    "paths": names,
                    "error": "load command size overflow"
                }));
                continue;
            }
        };
        let bytes = match cache.read(*header, total) {
            Ok(data) => data,
            Err(error) => {
                errors.push(json!({
                    "image_address": format!("0x{header:x}"),
                    "paths": names,
                    "error": error
                }));
                continue;
            }
        };
        let sections = match macho::cache_sections(&bytes) {
            Ok(sections) => sections,
            Err(error) => {
                errors.push(json!({
                    "image_address": format!("0x{header:x}"),
                    "paths": names,
                    "error": error
                }));
                continue;
            }
        };
        let mut slots = Vec::new();
        let mut section_error = None;
        for section in sections {
            if section.name != "__objc_stublist" || !section.segment.starts_with("__DATA") {
                continue;
            }
            if section.size % 8 != 0 {
                section_error = Some("invalid stub-list section size".to_owned());
                break;
            }
            let Ok(section_size) = usize::try_from(section.size) else {
                section_error = Some("stub-list section too large".to_owned());
                break;
            };
            if let Err(error) = cache.read(section.address, section_size) {
                section_error = Some(error);
                break;
            }
            for offset in (0..section.size).step_by(8) {
                let Some(slot) = section.address.checked_add(offset) else {
                    section_error = Some("stub-list address overflow".to_owned());
                    break;
                };
                slots.push(slot);
            }
            if section_error.is_some() {
                break;
            }
        }
        if let Some(error) = section_error {
            errors.push(json!({
                "image_address": format!("0x{header:x}"),
                "paths": names,
                "error": error
            }));
            continue;
        }
        if !slots.is_empty() {
            *counts.entry("images_with_stub_lists".into()).or_default() += 1;
        }
        for slot in slots {
            let parsed = (|| -> Result<(u64, u64, Value, String), String> {
                let stub = cache.pointer(slot)?;
                if stub == 0 {
                    return Err("null stub pointer".into());
                }
                let marker = u64::from_le_bytes(cache.read(stub, 8)?.try_into().unwrap());
                if !(1..=15).contains(&marker) {
                    return Err(format!("invalid stub marker {marker:#x}"));
                }
                let initializer = cache.pointer(
                    stub.checked_add(8)
                        .ok_or("stub initializer address overflow")?,
                )?;
                let detail = swift_stub::descriptor_details(cache, initializer);
                let status = detail
                    .get("context_status")
                    .and_then(Value::as_str)
                    .unwrap_or("unrecognized")
                    .to_owned();
                Ok((stub, initializer, detail, status))
            })();
            match parsed {
                Ok((stub, initializer, detail, status)) => {
                    *counts.entry(status.clone()).or_default() += 1;
                    *counts.entry("entries".into()).or_default() += 1;
                    if status != "nominal" {
                        findings.push(json!({
                            "paths": names,
                            "slot": format!("0x{slot:x}"),
                            "stub": format!("0x{stub:x}"),
                            "initializer": format!("0x{initializer:x}"),
                            "status": status,
                            "descriptor_details": detail
                        }));
                    }
                }
                Err(error) => errors.push(json!({
                    "paths": names,
                    "slot": format!("0x{slot:x}"),
                    "error": error
                })),
            }
        }
    }

    let mut count_json = Map::new();
    for (key, value) in counts {
        count_json.insert(key, json!(value));
    }
    Ok(json!({
        "image_count": paths.len(),
        "counts": Value::Object(count_json),
        "findings": findings,
        "errors": errors
    }))
}
