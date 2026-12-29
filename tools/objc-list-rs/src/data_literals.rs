// SPDX-License-Identifier: MIT
//! Static NSConstantData and NSConstantDate records in rebased Mach-O images.

use crate::{cache::Cache, literal_value, macho::Image};
use serde_json::{json, Value};

const DATA_STRIDE: u64 = 24;
const DATE_STRIDE: u64 = 16;

fn hex(address: u64) -> String {
    format!("{address:#x}")
}

fn data_record(
    image: &Image<'_>,
    cache: &Cache,
    section: &str,
    is_data: bool,
    address: u64,
) -> Result<Value, String> {
    let stride = if is_data { DATA_STRIDE } else { DATE_STRIDE };
    let raw = image.read(address, stride as usize)?;
    let isa = u64::from_le_bytes(raw[..8].try_into().unwrap());
    let mut row = json!({
        "section": section,
        "address": hex(address),
        "isa_address": hex(isa),
        "raw_hex": literal_value::bytes_hex(raw)
    });
    let decoded = (|| -> Result<(), String> {
        let actual = crate::categories::objc_class_name(cache, isa)?;
        let expected = if is_data {
            "NSConstantData"
        } else {
            "NSConstantDate"
        };
        if actual.as_deref() != Some(expected) {
            return Err(format!("expected {expected} at isa {isa:#x}"));
        }
        row["class_name"] = json!(expected);
        if !is_data {
            let interval = f64::from_le_bytes(raw[8..16].try_into().unwrap());
            row["time_interval"] = literal_value::float(interval);
        } else {
            let length = u64::from_le_bytes(raw[8..16].try_into().unwrap());
            let pointer = u64::from_le_bytes(raw[16..24].try_into().unwrap());
            row["length"] = json!(length);
            row["bytes_address"] = json!(hex(pointer));
            let end = pointer.checked_add(length);
            if length != 0
                && !image.sections.iter().any(|pool| {
                    (pool.segment.starts_with("__DATA") || pool.segment.starts_with("__TEXT"))
                        && pool.name == "__objc_databytes"
                        && pointer >= pool.address
                        && end.is_some_and(|end| {
                            pool.address
                                .checked_add(pool.size)
                                .is_some_and(|hi| end <= hi)
                        })
                })
            {
                return Err(format!("invalid data range at {pointer:#x}"));
            }
            let size = usize::try_from(length).map_err(|_| "data range too large")?;
            let image_bytes = if size == 0 {
                &[]
            } else {
                image.read(pointer, size)?
            };
            row["bytes_hex"] = json!(literal_value::bytes_hex(image_bytes));
            let cache_bytes = if size == 0 {
                Vec::new()
            } else {
                cache.read(pointer, size)?
            };
            if cache_bytes != image_bytes {
                row["cache_bytes_hex"] = json!(literal_value::bytes_hex(&cache_bytes));
            }
        }
        Ok(())
    })();
    if let Err(error) = decoded {
        row["error"] = json!(error);
    }
    Ok(row)
}

/// Decode all data/date literal records, preserving per-record errors as JSON.
pub fn decode(image: &Image<'_>, cache: &Cache) -> Result<Value, String> {
    let mut records = Vec::new();
    visit(image, cache, |row| {
        records.push(row);
        Ok(())
    })?;
    Ok(Value::Array(records))
}

pub fn visit(
    image: &Image<'_>,
    cache: &Cache,
    mut emit: impl FnMut(Value) -> Result<(), String>,
) -> Result<(), String> {
    for section in &image.sections {
        if !section.segment.starts_with("__DATA")
            || !matches!(section.name.as_str(), "__objc_dataobj" | "__objc_dateobj")
        {
            continue;
        }
        let is_data = section.name == "__objc_dataobj";
        let stride = if is_data { DATA_STRIDE } else { DATE_STRIDE };
        if section.size % stride != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        let end = section
            .address
            .checked_add(section.size)
            .ok_or("section overflow")?;
        let mut address = section.address;
        let label = format!("{},{}", section.segment, section.name);
        while address < end {
            emit(data_record(image, cache, &label, is_data, address)?)?;
            address = address.checked_add(stride).ok_or("section overflow")?;
        }
    }
    Ok(())
}
