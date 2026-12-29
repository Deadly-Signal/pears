// SPDX-License-Identifier: MIT
//! Stream cache-resident literal fields without requiring extracted images.
use crate::{cache::Cache, images, json_text, literal_value, macho::Section};
use serde_json::{json, Value};
use std::io::Write;

fn stride(name: &str) -> Option<u64> {
    match name {
        "__objc_intobj" | "__objc_arrayobj" | "__objc_dataobj" => Some(24),
        "__objc_floatobj" | "__objc_doubleobj" | "__objc_dateobj" => Some(16),
        "__objc_dictobj" => Some(40),
        _ => None,
    }
}

fn range(sections: &[Section], name: &str, ptr: u64, size: u64) -> Result<(), String> {
    if size == 0 {
        return Ok(());
    }
    let end = ptr.checked_add(size).ok_or("literal range overflow")?;
    if sections.iter().any(|section| {
        section.name == name
            && (section.segment.starts_with("__DATA")
                || (name == "__objc_databytes" && section.segment.starts_with("__TEXT")))
            && ptr >= section.address
            && section
                .address
                .checked_add(section.size)
                .is_some_and(|high| end <= high)
    }) {
        Ok(())
    } else {
        Err(format!("invalid {name} range at {ptr:#x}"))
    }
}

fn vector(cache: &Cache, sections: &[Section], ptr: u64, count: u64) -> Result<Vec<Value>, String> {
    let size = count.checked_mul(8).ok_or("vector size overflow")?;
    if size != 0 && ptr % 8 != 0 {
        return Err(format!("unaligned literal vector at {ptr:#x}"));
    }
    range(sections, "__objc_arraydata", ptr, size)?;
    let mut values = Vec::new();
    for offset in (0..size).step_by(8) {
        let value = cache.pointer(ptr + offset)?;
        values.push(if value == 0 {
            Value::Null
        } else {
            json!(format!("{value:#x}"))
        });
    }
    Ok(values)
}

fn record(
    cache: &Cache,
    sections: &[Section],
    section: &Section,
    address: u64,
    image: u64,
) -> Result<Value, String> {
    let name = section.name.as_str();
    let raw = cache.read(address, stride(name).ok_or("unknown literal")? as usize)?;
    let word = |offset| u64::from_le_bytes(raw[offset..offset + 8].try_into().unwrap());
    let mut row = json!({"image":format!("{image:#x}"),"section":format!("{},{}",section.segment,name),
        "address":format!("{address:#x}"),"isa_address":format!("{:#x}",cache.pointer(address)?)});
    match name {
        "__objc_intobj" => {
            let encoding = cache.pointer(address + 8)?;
            row["encoding_address"] = json!(format!("{encoding:#x}"));
            row["encoding"] = match cache.string_bytes(encoding)? {
                Some(bytes) => json!(json_text::decode(&bytes)),
                None => Value::Null,
            };
            row["signed_storage"] = json!(i64::from_le_bytes(raw[16..24].try_into().unwrap()));
        }
        "__objc_floatobj" => {
            row["value_bits"] = json!(format!(
                "{:08x}",
                u32::from_le_bytes(raw[8..12].try_into().unwrap())
            ));
            row["value"] = literal_value::float(f64::from(f32::from_le_bytes(
                raw[8..12].try_into().unwrap(),
            )));
        }
        "__objc_doubleobj" | "__objc_dateobj" => {
            row["value_bits"] = json!(format!("{:016x}", word(8)));
            row["value"] = literal_value::float(f64::from_bits(word(8)));
        }
        "__objc_arrayobj" | "__objc_dictobj" => {
            let dict = name == "__objc_dictobj";
            let count = word(if dict { 16 } else { 8 });
            let objects = cache.pointer(address + if dict { 32 } else { 16 })?;
            row["count"] = json!(count);
            row["objects_address"] = json!(format!("{objects:#x}"));
            row["objects"] = json!(vector(cache, sections, objects, count)?);
            if dict {
                let keys = cache.pointer(address + 24)?;
                row["options"] = json!(word(8));
                row["keys_address"] = json!(format!("{keys:#x}"));
                row["keys"] = json!(vector(cache, sections, keys, count)?);
            }
        }
        "__objc_dataobj" => {
            let length = word(8);
            let ptr = cache.pointer(address + 16)?;
            range(sections, "__objc_databytes", ptr, length)?;
            row["length"] = json!(length);
            row["bytes_address"] = json!(format!("{ptr:#x}"));
            let bytes = cache.read(ptr, usize::try_from(length).map_err(|_| "data too large")?)?;
            row["bytes_hex"] = json!(literal_value::bytes_hex(&bytes));
        }
        _ => unreachable!(),
    }
    Ok(row)
}

/// Emit one JSON line per record, failing with its address on malformed data.
pub fn stream(cache: &Cache, output: &mut impl Write) -> Result<(), String> {
    for (image, _) in images::paths(cache)? {
        let layout = cache.image_layout(image)?;
        for section in &layout.sections {
            let Some(size) = stride(&section.name) else {
                continue;
            };
            if !section.segment.starts_with("__DATA") {
                continue;
            }
            let end = section
                .address
                .checked_add(section.size)
                .ok_or("section overflow")?;
            if section.size % size != 0 {
                return Err(format!("invalid literal section size at {image:#x}"));
            }
            for address in (section.address..end).step_by(size as usize) {
                let row =
                    record(cache, &layout.sections, section, address, image).map_err(|error| {
                        format!("literal {address:#x} in image {image:#x}: {error}")
                    })?;
                json_text::write(output, &row).map_err(|error| error.to_string())?;
                output.write_all(b"\n").map_err(|error| error.to_string())?;
            }
        }
    }
    Ok(())
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn validates_pool_boundaries_without_overflow() {
        let sections = [Section {
            segment: "__DATA_CONST".into(),
            name: "__objc_arraydata".into(),
            address: 0x1000,
            size: 16,
            flags: 0,
        }];
        assert!(range(&sections, "__objc_arraydata", 0x1000, 16).is_ok());
        assert!(range(&sections, "__objc_arraydata", 0x1010, 0).is_ok());
        assert!(range(&sections, "__objc_arraydata", 0x1008, 16).is_err());
        assert!(range(&sections, "__objc_arraydata", u64::MAX, 2).is_err());
        assert!(range(&sections, "__objc_databytes", 0x1000, 8).is_err());
        assert_eq!(stride("__objc_unknown"), None);
    }
}
