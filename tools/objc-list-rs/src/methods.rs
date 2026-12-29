// SPDX-License-Identifier: MIT
//! Objective-C direct and small relative method-list decoding.
use crate::{cache::Cache, type_encoding};
use serde_json::{json, Value};

fn signed_relative(base: u64, value: i32) -> Result<u64, String> {
    if value == 0 {
        return Ok(0);
    }
    if value < 0 {
        base.checked_sub(u64::from(value.unsigned_abs()))
            .ok_or_else(|| "relative method pointer underflows".into())
    } else {
        base.checked_add(value as u64)
            .ok_or_else(|| "relative method pointer overflows".into())
    }
}
fn string(cache: &Cache, address: u64) -> Result<Value, String> {
    match cache.string_bytes(address)? {
        None => Ok(Value::Null),
        Some(bytes) => Ok(json!(crate::json_text::decode(&bytes))),
    }
}

pub(crate) fn targets(cache: &Cache, pointer: u64) -> Result<Vec<(Option<u64>, u64)>, String> {
    if pointer == 0 {
        return Ok(Vec::new());
    }
    if pointer & 1 == 0 {
        return Ok(vec![(None, pointer)]);
    }
    let base = pointer & !1;
    let header = cache.read(base, 8)?;
    let stride = u32::from_le_bytes(header[0..4].try_into().unwrap());
    let count = u32::from_le_bytes(header[4..8].try_into().unwrap());
    if stride != 8 {
        return Err(format!("unsupported relative-list entry size {stride}"));
    }
    let size = usize::try_from(count)
        .map_err(|_| "relative-list too large")?
        .checked_mul(8)
        .ok_or("relative-list overflow")?;
    let data = cache.read(base.checked_add(8).ok_or("entry overflow")?, size)?;
    let mut result = Vec::new();
    for (index, entry) in data.chunks_exact(8).enumerate() {
        let raw = u64::from_le_bytes(entry.try_into().unwrap());
        let offset = (raw >> 16) as i64;
        let offset = if offset & (1 << 47) != 0 {
            offset - (1 << 48)
        } else {
            offset
        };
        let at = base
            .checked_add(8 + index as u64 * 8)
            .ok_or("entry overflow")?;
        let target = if offset < 0 {
            at.checked_sub((-offset) as u64)
        } else {
            at.checked_add(offset as u64)
        }
        .ok_or("relative list target overflows")?;
        result.push((Some(raw & 0xffff), target));
    }
    Ok(result)
}

pub fn decode(cache: &Cache, pointer: u64, structured: bool) -> Result<Value, String> {
    let mut lists = Vec::new();
    for (image_index, address) in targets(cache, pointer)? {
        let header = cache.read(address, 8)?;
        let flags = u32::from_le_bytes(header[..4].try_into().unwrap());
        let count = u32::from_le_bytes(header[4..].try_into().unwrap());
        let stride = flags & 0xfffc;
        let small = flags & 0x80000000 != 0;
        let direct = flags & 0x40000000 != 0;
        let type_buffer = flags & 0x20000000 != 0;
        let minimum = if small { 12 } else { 24 };
        if stride < minimum && (count != 0 || stride != 0) {
            return Err(format!(
                "invalid method entry size {stride} at {address:#x}"
            ));
        }
        if !small && (direct || type_buffer) {
            return Err("unsupported pointer method-list flags".into());
        }
        if type_buffer && !direct {
            return Err("type-buffer offsets require direct selectors".into());
        }
        let bytes = usize::try_from(
            u64::from(count)
                .checked_mul(u64::from(stride))
                .ok_or("method list overflow")?,
        )
        .map_err(|_| "method list too large")?;
        let start = address.checked_add(8).ok_or("entry overflow")?;
        let data = cache.read(start, bytes)?;
        let mut methods = Vec::new();
        // Shared empty lists can legally carry a zero stride.
        for (index, entry) in data.chunks_exact(stride.max(1) as usize).enumerate() {
            let at = start
                .checked_add(index as u64 * u64::from(stride))
                .ok_or("entry overflow")?;
            let field = |offset| at.checked_add(offset).ok_or("field overflow");
            let (name, types, imp) = if small {
                let n = i32::from_le_bytes(entry[0..4].try_into().unwrap());
                let t = i32::from_le_bytes(entry[4..8].try_into().unwrap());
                let f = i32::from_le_bytes(entry[8..12].try_into().unwrap());
                let selector = if direct {
                    cache
                        .selector_base
                        .checked_add(u64::from(n as u32))
                        .ok_or("selector overflow")?
                } else {
                    let refaddr = signed_relative(at, n)?;
                    if refaddr == 0 {
                        0
                    } else {
                        cache.pointer(refaddr)?
                    }
                };
                let typeaddr = if type_buffer {
                    cache
                        .selector_base
                        .checked_add(u64::from(t as u32))
                        .ok_or("type overflow")?
                } else {
                    signed_relative(field(4)?, t)?
                };
                (selector, typeaddr, signed_relative(field(8)?, f)?)
            } else {
                (
                    cache.pointer(at)?,
                    cache.pointer(field(8)?)?,
                    cache.pointer(field(16)?)?,
                )
            };
            let types = string(cache, types)?;
            let decoded = structured.then(|| type_encoding::method(types.as_str()));
            let mut method = json!({"selector":string(cache,name)?,"types":types,
                "implementation":if imp == 0 { Value::Null } else { json!(format!("{imp:#x}")) }});
            if let Some(decoded) = decoded {
                method["decoded_types"] = decoded;
            }
            methods.push(method);
        }
        let mut list = json!({"address":format!("{address:#x}"),"image_index":image_index,
            "entry_size":stride,"flags":format!("{flags:#x}"),"count":count});
        list["methods"] = Value::Array(methods);
        lists.push(list);
    }
    let mut result = json!({"pointer":format!("{pointer:#x}")});
    result["lists"] = Value::Array(lists);
    Ok(result)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn signed_relative_boundaries() {
        assert_eq!(signed_relative(0x100, -4).unwrap(), 0xfc);
        assert_eq!(signed_relative(0x100, 4).unwrap(), 0x104);
        assert_eq!(signed_relative(0x100, 0).unwrap(), 0);
        assert!(signed_relative(1, -4).is_err());
    }
}
