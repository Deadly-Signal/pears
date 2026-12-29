// SPDX-License-Identifier: MIT
//! Cache-aware Objective-C property-list decoder.
use crate::{cache::Cache, methods, type_encoding};
use serde_json::{json, Value};

mod attributes;

pub fn decode(cache: &Cache, pointer: u64) -> Result<Value, String> {
    let mut lists = Vec::new();
    for (image_index, address) in methods::targets(cache, pointer)? {
        let header = cache.read(address, 8)?;
        let stride = u32::from_le_bytes(header[..4].try_into().unwrap());
        let count = u32::from_le_bytes(header[4..].try_into().unwrap());
        if (stride < 16 && (count != 0 || stride != 0)) || stride % 8 != 0 {
            return Err(format!(
                "invalid property entry size {stride} at {address:#x}"
            ));
        }
        let size = usize::try_from(
            u64::from(count)
                .checked_mul(u64::from(stride))
                .ok_or("property list overflow")?,
        )
        .map_err(|_| "property list too large")?;
        let start = address.checked_add(8).ok_or("property entry overflow")?;
        cache.read(start, size)?;
        let mut properties = Vec::new();
        for index in 0..count as usize {
            let at = start
                .checked_add(index as u64 * u64::from(stride))
                .ok_or("property entry overflow")?;
            let name_ptr = cache.pointer(at)?;
            let attrs_ptr = cache.pointer(at.checked_add(8).ok_or("property field overflow")?)?;
            let name = string(cache, name_ptr)?;
            let raw = string(cache, attrs_ptr)?;
            let mut decoded = attributes::parse(raw.as_deref());
            let encoding = decoded["type_encoding"].as_str().map(str::to_owned);
            decoded["decoded_type"] = encoding
                .as_deref()
                .map(type_encoding::single)
                .unwrap_or(Value::Null);
            properties.push(json!({"name":name,"attributes":raw,"decoded_attributes":decoded}));
        }
        lists.push(
            json!({"address":format!("{address:#x}"),"image_index":image_index,
            "properties":properties}),
        );
    }
    Ok(Value::Array(lists))
}

fn string(cache: &Cache, address: u64) -> Result<Option<String>, String> {
    cache
        .string_bytes(address)?
        .map(|bytes| Ok(crate::json_text::decode(&bytes)))
        .transpose()
}
