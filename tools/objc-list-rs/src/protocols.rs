// SPDX-License-Identifier: MIT
//! Cache-aware Objective-C protocol references, records, and adoption graphs.
use crate::{cache::Cache, methods, properties, type_encoding};
use serde_json::{json, Value};
use std::collections::{HashSet, VecDeque};

fn hx(value: u64) -> Value {
    if value == 0 {
        Value::Null
    } else {
        json!(format!("{value:#x}"))
    }
}

fn string(cache: &Cache, address: u64) -> Result<Value, String> {
    match cache.string_bytes(address)? {
        None => Ok(Value::Null),
        Some(bytes) => Ok(json!(crate::json_text::decode(&bytes))),
    }
}

pub(crate) fn protocol_name(cache: &Cache, address: u64) -> Result<Value, String> {
    if address == 0 {
        return Err("null protocol reference".into());
    }
    let name_pointer = cache.pointer(address.checked_add(8).ok_or("address overflow")?)?;
    string(cache, name_pointer)
}

/// Decode direct or tagged class/protocol adoption lists.
pub fn references(cache: &Cache, pointer: u64) -> Result<Value, String> {
    let mut lists = Vec::new();
    for (image_index, address) in methods::targets(cache, pointer)? {
        let header = cache.read(address, 8)?;
        let count = u64::from_le_bytes(header[..8].try_into().unwrap());
        let bytes = usize::try_from(count.checked_mul(8).ok_or("table overflow")?)
            .map_err(|_| "table too large")?;
        cache.read(address.checked_add(8).ok_or("address overflow")?, bytes)?;
        let mut entries = Vec::new();
        for index in 0..count {
            let at = address
                .checked_add(8)
                .and_then(|base| base.checked_add(index.checked_mul(8)?))
                .ok_or("address overflow")?;
            let target = cache.pointer(at)?;
            entries.push(json!({"address":hx(target),"name":protocol_name(cache,target)?}));
        }
        lists.push(json!({"address":hx(address),"image_index":image_index,
            "protocols":entries}));
    }
    Ok(Value::Array(lists))
}

/// Decode one protocol_t, honoring the size-gated trailing fields.
pub fn record(cache: &Cache, address: u64) -> Result<Value, String> {
    let header = cache.read(address.checked_add(64).ok_or("address overflow")?, 8)?;
    let size = u32::from_le_bytes(header[..4].try_into().unwrap());
    let flags = u32::from_le_bytes(header[4..].try_into().unwrap());
    if size < 72 {
        return Err(format!("short protocol record at {address:#x}: {size}"));
    }
    cache.read(
        address,
        usize::try_from(size).map_err(|_| "protocol record too large")?,
    )?;
    let ptr = |offset: u64| -> Result<u64, String> {
        cache.pointer(address.checked_add(offset).ok_or("address overflow")?)
    };
    let method_names = [
        "required_instance",
        "required_class",
        "optional_instance",
        "optional_class",
    ];
    let mut method_groups = serde_json::Map::new();
    let mut total = 0u64;
    for (index, name) in method_names.iter().enumerate() {
        let decoded = methods::decode(cache, ptr(24 + index as u64 * 8)?, true)?;
        for list in decoded["lists"]
            .as_array()
            .ok_or("invalid method list result")?
        {
            total = total
                .checked_add(list["count"].as_u64().ok_or("invalid method count")?)
                .ok_or("method count overflow")?;
        }
        method_groups.insert((*name).to_owned(), decoded);
    }
    let extended = if size >= 80 { ptr(72)? } else { 0 };
    let demangled = if size >= 88 { ptr(80)? } else { 0 };
    let class_properties = if size >= 96 { ptr(88)? } else { 0 };
    let extended_types = if extended == 0 {
        Value::Null
    } else {
        let bytes = usize::try_from(total.checked_mul(8).ok_or("table overflow")?)
            .map_err(|_| "table too large")?;
        cache.read(extended, bytes)?;
        let mut values = Vec::new();
        for index in 0..total {
            let at = extended
                .checked_add(index.checked_mul(8).ok_or("address overflow")?)
                .ok_or("address overflow")?;
            values.push(string(cache, cache.pointer(at)?)?);
        }
        Value::Array(values)
    };
    let decoded_extended = if let Value::Array(values) = &extended_types {
        Value::Array(
            values
                .iter()
                .map(|value| type_encoding::method(value.as_str()))
                .collect(),
        )
    } else {
        Value::Null
    };
    let mut result = json!({
        "address":hx(address),
        "name":protocol_name(cache,address)?,
        "size":size,
        "flags":flags,
        "demangled_name":string(cache,demangled)?,
        "adopted":references(cache,ptr(16)?)?,
        "instance_properties":properties::decode(cache,ptr(56)?)?,
        "class_properties":properties::decode(cache,class_properties)?,
        "extended_method_types_address":hx(extended),
        "extended_method_types":extended_types,
    });
    result["methods"] = Value::Object(method_groups);
    result["decoded_extended_method_types"] = decoded_extended;
    Ok(result)
}

/// Expand protocol adoption once per address, preserving cycles as references.
pub fn graph(cache: &Cache, roots: &[u64]) -> Result<Value, String> {
    let mut queue = VecDeque::from(roots.to_vec());
    let mut seen = HashSet::new();
    let mut result = Vec::new();
    while let Some(address) = queue.pop_front() {
        if !seen.insert(address) {
            continue;
        }
        let item = record(cache, address)?;
        for group in item["adopted"]
            .as_array()
            .ok_or("invalid adopted protocol lists")?
        {
            for protocol in group["protocols"]
                .as_array()
                .ok_or("invalid protocol references")?
            {
                let text = protocol["address"]
                    .as_str()
                    .ok_or("null protocol reference")?;
                queue.push_back(
                    u64::from_str_radix(text.strip_prefix("0x").unwrap_or(text), 16)
                        .map_err(|e| e.to_string())?,
                );
            }
        }
        result.push(item);
    }
    Ok(Value::Array(result))
}
