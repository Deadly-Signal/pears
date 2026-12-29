// SPDX-License-Identifier: MIT
//! Modern dyld Objective-C optimization header and lookup table enumeration.
//! Layout reference: apple-oss-distributions/dyld, common/OptimizerObjC.h.
use crate::{cache::Cache, json_text};
use serde_json::{json, Value};
use std::io::Write;

const HASH_PREFIX: u64 = 32 + 256 * 4;
const OBJECT_MASK: u64 = (1 << 47) - 1;

fn uint(data: &[u8], offset: usize) -> u32 {
    u32::from_le_bytes(data[offset..offset + 4].try_into().unwrap())
}

fn word(data: &[u8], offset: usize) -> u64 {
    u64::from_le_bytes(data[offset..offset + 8].try_into().unwrap())
}

fn add(base: u64, offset: u64) -> Result<u64, String> {
    base.checked_add(offset)
        .ok_or_else(|| "optimization address overflow".into())
}

fn addr(address: Option<u64>) -> Option<String> {
    address.map(|address| format!("{address:#x}"))
}

fn emit(out: &mut impl Write, row: Value) -> Result<(), String> {
    json_text::write(out, &row).map_err(|error| error.to_string())?;
    out.write_all(b"\n").map_err(|error| error.to_string())
}

pub fn stream(cache: &Cache, selection: Option<&str>, out: &mut impl Write) -> Result<(), String> {
    let (base, offset, size) = cache.objc_optimization_location()?;
    if size < 56 {
        return Err("truncated Objective-C optimization header".into());
    }
    let bytes = cache.read_main(offset, size.min(72) as usize)?;
    let version = uint(&bytes, 0);
    if version == 2 && bytes.len() < 72 {
        return Err("truncated version 2 Objective-C optimization header".into());
    }
    let address = |field| match word(&bytes, field) {
        0 => Ok(None),
        offset => add(base, offset).map(Some),
    };
    let selector = address(24)?;
    let class = address(32)?;
    let protocol = address(40)?;
    emit(
        out,
        json!({
            "kind":"optimization_header", "version":version, "flags":uint(&bytes,4),
            "cache_base":addr(Some(base)), "address":addr(Some(add(base,offset)?)), "size":size,
            "header_info_ro":addr(address(8)?), "header_info_rw":addr(address(16)?),
            "selector_table":addr(selector), "class_table":addr(class), "protocol_table":addr(protocol),
            "relative_method_selector_base":addr(address(48)?),
            "relative_method_selector_size":(version == 2).then(|| word(&bytes,56)),
            "relative_method_types_size":(version == 2).then(|| word(&bytes,64)),
        }),
    )?;
    for (name, address) in [
        ("selector", selector),
        ("class", class),
        ("protocol", protocol),
    ] {
        if let Some(address) = address.filter(|_| selection.is_none_or(|value| value == name)) {
            table(cache, out, name, address, base)?;
        }
    }
    Ok(())
}

fn object(base: u64, raw: u64) -> Result<Value, String> {
    let offset = (raw >> 1) & OBJECT_MASK;
    if raw & 1 != 0 || offset == 0 {
        return Err("invalid optimization object entry".into());
    }
    Ok(json!({"address":addr(Some(add(base, offset)?)), "image_index":raw >> 48}))
}

fn table(
    cache: &Cache,
    out: &mut impl Write,
    name: &str,
    address: u64,
    base: u64,
) -> Result<(), String> {
    let header = cache.read(address, 32)?;
    let version = uint(&header, 0);
    let capacity = uint(&header, 4) as usize;
    let occupied = uint(&header, 8) as usize;
    let shift = uint(&header, 12);
    let tab_size = u64::from(uint(&header, 16)) + 1;
    if version != 0 || occupied > capacity || shift > 64 || !tab_size.is_power_of_two() {
        return Err(format!(
            "invalid {name} optimization table header at {address:#x}"
        ));
    }
    let object_table = name != "selector";
    let start = add(address, HASH_PREFIX + tab_size)?;
    let entries = cache.read_contiguous(start, capacity * if object_table { 13 } else { 5 })?;
    let duplicates = if object_table {
        let count_address = add(start, entries.len() as u64)?;
        let count = uint(&cache.read(count_address, 4)?, 0) as usize;
        cache.read_contiguous(add(count_address, 4)?, count * 8)?
    } else {
        Vec::new()
    };
    emit(
        out,
        json!({
            "kind":"optimization_table", "table":name, "address":addr(Some(address)),
            "version":version, "capacity":capacity, "occupied":occupied,
            "shift":shift, "mask":tab_size-1, "salt":format!("{:#x}",word(&header,24)),
            "duplicate_targets":duplicates.len()/8,
        }),
    )?;
    let mut count = 0;
    for slot in 0..capacity {
        let offset = uint(&entries, capacity + slot * 4) as i32;
        if offset == 0 {
            continue;
        }
        count += 1;
        let string = address
            .checked_add_signed(offset.into())
            .ok_or("optimization string overflow")?;
        let bytes = cache
            .string_bytes(string)?
            .ok_or("null optimization name")?;
        let mut row = json!({
            "kind":"optimization_entry","table":name,"slot":slot,"check_byte":entries[slot],
            "name_address":addr(Some(string)), "name":json_text::decode(&bytes),
        });
        if object_table {
            let raw = word(&entries, capacity * 5 + slot * 8);
            let targets = if raw & 1 == 0 {
                vec![object(base, raw)?]
            } else {
                let index = ((raw >> 1) & OBJECT_MASK) as usize;
                let count = (raw >> 48) as usize;
                let range = duplicates
                    .get(index * 8..(index + count) * 8)
                    .filter(|_| count > 1)
                    .ok_or("invalid optimization duplicate range")?;
                range
                    .chunks_exact(8)
                    .map(|entry| object(base, word(entry, 0)))
                    .collect::<Result<Vec<_>, _>>()?
            };
            row["targets"] = Value::Array(targets);
        }
        emit(out, row)?;
    }
    if count != occupied {
        return Err(format!(
            "{name} optimization table occupancy mismatch: {count} != {occupied}"
        ));
    }
    Ok(())
}
