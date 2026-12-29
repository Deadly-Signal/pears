// SPDX-License-Identifier: MIT
//! Decode Objective-C constant array and dictionary pointer vectors.
use crate::{cache::Cache, literal_value, macho::Image};
use serde_json::{json, Value};

const ARRAY: &str = "__objc_arrayobj";
const DICTIONARY: &str = "__objc_dictobj";
const ARRAY_DATA: &str = "__objc_arraydata";

fn hex(value: u64) -> String {
    format!("{value:#x}")
}

fn vector(
    image: &Image<'_>,
    spans: &[(u64, u64)],
    pointer: u64,
    count: u64,
) -> Result<Value, String> {
    if count == 0 {
        return Ok(json!([]));
    }
    let bad_range = || format!("invalid array-data range at {pointer:#x}");
    let size = count.checked_mul(8).ok_or_else(bad_range)?;
    let end = pointer.checked_add(size).ok_or_else(bad_range)?;
    if pointer == 0
        || pointer % 8 != 0
        || !spans.iter().any(|(base, length)| {
            base.checked_add(*length)
                .is_some_and(|span_end| pointer >= *base && end <= span_end)
        })
    {
        return Err(format!("invalid array-data range at {pointer:#x}"));
    }
    let bytes = image.read(
        pointer,
        usize::try_from(size).map_err(|_| "array-data too large")?,
    )?;
    let values: Vec<Value> = bytes
        .chunks_exact(8)
        .map(|chunk| {
            let value = u64::from_le_bytes(chunk.try_into().unwrap());
            if value == 0 {
                Value::Null
            } else {
                json!(hex(value))
            }
        })
        .collect();
    Ok(Value::Array(values))
}

/// Return the complete ordered collection-literal JSON array.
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
    let spans: Vec<_> = image
        .sections
        .iter()
        .filter(|section| section.segment.starts_with("__DATA") && section.name == ARRAY_DATA)
        .map(|section| (section.address, section.size))
        .collect();
    for section in &image.sections {
        if !section.segment.starts_with("__DATA") {
            continue;
        }
        let (stride, expected) = match section.name.as_str() {
            ARRAY => (24u64, "NSConstantArray"),
            DICTIONARY => (40u64, "NSConstantDictionary"),
            _ => continue,
        };
        if section.size % stride != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        let count = section.size / stride;
        for index in 0..count {
            let address = section
                .address
                .checked_add(index.checked_mul(stride).ok_or("section overflow")?)
                .ok_or("section overflow")?;
            let raw = image.read(address, stride as usize)?;
            let word = |at: usize| u64::from_le_bytes(raw[at..at + 8].try_into().unwrap());
            let isa = word(0);
            let mut row = json!({
                "section": format!("{},{}", section.segment, section.name),
                "address": hex(address),
                "isa_address": hex(isa),
                "raw_hex": literal_value::bytes_hex(raw)
            });
            let result = (|| -> Result<(), String> {
                if crate::categories::objc_class_name(cache, isa)?.as_deref() != Some(expected) {
                    return Err(format!("expected {expected} at isa {isa:#x}"));
                }
                row["class_name"] = json!(expected);
                let (element_count, objects, keys, options) = if section.name == DICTIONARY {
                    (word(16), word(32), Some(word(24)), Some(word(8)))
                } else {
                    (word(8), word(16), None, None)
                };
                if let Some(options) = options {
                    row["options"] = json!(options);
                    row["keys_address"] = json!(hex(keys.unwrap()));
                }
                row["count"] = json!(element_count);
                row["objects_address"] = json!(hex(objects));
                row["objects"] = vector(image, &spans, objects, element_count)?;
                if let Some(keys) = keys {
                    row["keys"] = vector(image, &spans, keys, element_count)?;
                }
                Ok(())
            })();
            if let Err(error) = result {
                row["error"] = json!(error);
            }
            emit(row)?;
        }
    }
    Ok(())
}
