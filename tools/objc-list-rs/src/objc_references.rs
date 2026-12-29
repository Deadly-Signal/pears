// SPDX-License-Identifier: MIT
//! Resolve static references from rebased Objective-C data sections.
use crate::{cache::Cache, macho::Image};
use serde_json::{json, Value};

const KINDS: [(&str, &str); 4] = [
    ("__objc_selrefs", "selector"),
    ("__objc_classrefs", "class"),
    ("__objc_superrefs", "super"),
    ("__objc_protorefs", "protocol"),
];

fn cache_string(cache: &Cache, address: u64) -> Result<Value, String> {
    match cache.string_bytes(address)? {
        None => Ok(Value::Null),
        Some(bytes) => Ok(json!(crate::json_text::decode(&bytes))),
    }
}

/// Return all reference rows, retaining null slots and individual decode errors.
pub fn decode(image: &Image<'_>, cache: &Cache) -> Result<Value, String> {
    let mut rows = Vec::new();
    visit(image, cache, |row| {
        rows.push(row);
        Ok(())
    })?;
    Ok(Value::Array(rows))
}

pub fn visit(
    image: &Image<'_>,
    cache: &Cache,
    mut emit: impl FnMut(Value) -> Result<(), String>,
) -> Result<(), String> {
    let sections: Vec<_> = image
        .sections
        .iter()
        .filter(|section| {
            section.segment.starts_with("__DATA")
                && KINDS.iter().any(|(name, _)| section.name == *name)
        })
        .collect();
    if sections.is_empty() {
        return Ok(());
    }

    for section in sections {
        let kind = KINDS
            .iter()
            .find(|(name, _)| section.name == *name)
            .map(|(_, kind)| *kind)
            .expect("section kind was filtered above");
        if section.size % 8 != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        let count = usize::try_from(section.size / 8).map_err(|_| "reference section too large")?;
        for index in 0..count {
            let offset = (index as u64).checked_mul(8).ok_or("section overflow")?;
            let slot_address = section
                .address
                .checked_add(offset)
                .ok_or("section overflow")?;
            let target = image.u64(slot_address)?;
            let mut row = json!({
                "section": format!("{},{}", section.segment, section.name),
                "slot_address": format!("{slot_address:#x}"),
                "reference_kind": kind,
                "address": if target == 0 { Value::Null } else { json!(format!("{target:#x}")) },
                "name": Value::Null
            });
            if target != 0 {
                let resolved = match kind {
                    "selector" => cache_string(cache, target),
                    "protocol" => crate::protocols::protocol_name(cache, target),
                    // A super reference may name either a class or metaclass; do
                    // not follow its superclass pointer or simulate dispatch.
                    "class" | "super" => {
                        crate::categories::objc_class_name(cache, target).map(|name| json!(name))
                    }
                    _ => unreachable!(),
                };
                match resolved {
                    Ok(name) => row["name"] = name,
                    Err(error) => row["error"] = json!(error),
                }
            }
            emit(row)?;
        }
    }
    Ok(())
}
