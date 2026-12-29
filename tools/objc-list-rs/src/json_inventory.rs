// SPDX-License-Identifier: MIT
//! Python-compatible JSON for static Objective-C class inventory.
use crate::macho::Image;
use serde_json::{json, Value};
use std::collections::HashMap;

fn add(a: u64, b: u64) -> Result<u64, String> {
    a.checked_add(b).ok_or_else(|| "address overflow".into())
}
fn addr(v: u64) -> Value {
    if v == 0 {
        Value::Null
    } else {
        json!(format!("{v:#x}"))
    }
}
fn string(image: &Image<'_>, pointer: u64) -> Result<Value, String> {
    match image.string(pointer)? {
        None => Ok(Value::Null),
        Some(bytes) => Ok(json!(crate::json_text::decode(&bytes))),
    }
}
fn layout(image: &Image<'_>, pointer: u64, size: u32) -> Value {
    layout_with(pointer, size, |a| image.read(a, 1).map(|b| b[0]))
}
pub(crate) fn layout_with(
    pointer: u64,
    size: u32,
    read: impl Fn(u64) -> Result<u8, String>,
) -> Value {
    if pointer == 0 {
        return Value::Null;
    }
    let bound = (u64::from(size) + 7) / 8 + 1;
    let limit = bound.min(65536);
    let mut raw = String::new();
    let mut runs = Vec::new();
    let mut status = "ok";
    let mut error = None;
    let mut word = 0u64;
    let mut terminated = false;
    for i in 0..limit {
        let byte = match add(pointer, i).and_then(&read) {
            Ok(v) => v,
            Err(e) => {
                status = "unreadable";
                error = Some(e);
                break;
            }
        };
        raw.push_str(&format!("{byte:02x}"));
        if byte == 0 {
            terminated = true;
            break;
        }
        let skip = byte >> 4;
        let scan = byte & 15;
        word += u64::from(skip);
        runs.push(json!({"skip_words":skip,"scan_words":scan,"scan_start_word":word}));
        word += u64::from(scan);
        if word > (u64::from(size) + 7) / 8 {
            status = "out_of_bounds";
            break;
        }
    }
    if !terminated && status == "ok" {
        status = if limit < bound {
            "limit_exceeded"
        } else {
            "unterminated"
        };
    }
    let mut result =
        json!({"address":format!("{pointer:#x}"),"raw_hex":raw,"runs":runs,"status":status});
    if let Some(error) = error {
        result["error"] = json!(error);
    }
    result
}
fn side(image: &Image<'_>, address: u64) -> Result<Value, String> {
    let isa = image.u64(address)?;
    let superclass = image.u64(add(address, 8)?)?;
    let ro = image.u64(add(address, 32)?)? & !7;
    let flags = image.u32(ro)?;
    let size = image.u32(add(ro, 8)?)?;
    let layout_ptr = image.u64(add(ro, 16)?)?;
    let weak = image.u64(add(ro, 56)?)?;
    Ok(json!({"address":addr(address),"isa_address":addr(isa),
        "superclass_address":addr(superclass),"ro_address":addr(ro),
        "flags":flags,"instance_start":image.u32(add(ro,4)?)?,"instance_size":size,
        "name":string(image,image.u64(add(ro,24)?)?)?,
        "methods_address":addr(image.u64(add(ro,32)?)?),
        "protocols_address":addr(image.u64(add(ro,40)?)?),
        "ivars_address":addr(image.u64(add(ro,48)?)?),
        "properties_address":addr(image.u64(add(ro,64)?)?),
        "ivar_layout":if flags & 1 == 0 { layout(image,layout_ptr,size) } else { Value::Null },
        "non_metaclass_address":if flags & 1 != 0 { addr(layout_ptr) } else { Value::Null },
        "weak_ivar_layout":layout(image,weak,size)}))
}
fn ivars(image: &Image<'_>, address: u64) -> Result<Vec<Value>, String> {
    if address == 0 {
        return Ok(Vec::new());
    }
    let stride = u64::from(image.u32(address)?);
    let count = u64::from(image.u32(add(address, 4)?)?);
    if stride < 32 {
        return Err("unsupported ivar stride".into());
    }
    let start = add(address, 8)?;
    let len = count.checked_mul(stride).ok_or("ivar list overflow")?;
    image.read(
        start,
        usize::try_from(len).map_err(|_| "ivar list too large")?,
    )?;
    let mut out = Vec::new();
    for i in 0..count {
        let entry = add(start, i * stride)?;
        let offset = image.u64(entry)?;
        out.push(json!({"name":string(image,image.u64(add(entry,8)?)?)?,
            "type":string(image,image.u64(add(entry,16)?)?)?,
            "offset":if offset==0 { Value::Null } else { json!(image.u32(offset)?) },
            "alignment_log2":image.u32(add(entry,24)?)?,"size":image.u32(add(entry,28)?)?}));
    }
    Ok(out)
}
pub fn inventory(image: &Image<'_>) -> Result<Value, String> {
    let mut entries: Vec<(u64, Vec<Value>)> = Vec::new();
    let mut indices = HashMap::new();
    let mut found = false;
    for section in &image.sections {
        if !section.segment.starts_with("__DATA")
            || !matches!(
                section.name.as_str(),
                "__objc_classlist" | "__objc_nlclslist"
            )
        {
            continue;
        }
        found = true;
        if section.size % 8 != 0 {
            return Err("invalid class list size".into());
        }
        image.read(
            section.address,
            usize::try_from(section.size).map_err(|_| "section too large")?,
        )?;
        for offset in (0..section.size).step_by(8) {
            let slot = add(section.address, offset)?;
            let ptr = image.u64(slot)?;
            if ptr == 0 {
                return Err("null class pointer".into());
            }
            let index = *indices.entry(ptr).or_insert_with(|| {
                entries.push((ptr, Vec::new()));
                entries.len() - 1
            });
            entries[index].1.push(json!({"section":format!("{},{}",section.segment,section.name),"slot_address":format!("{slot:#x}")}));
        }
    }
    if !found {
        return Err("missing class list".into());
    }
    let mut classes = Vec::new();
    let mut names = HashMap::new();
    for (address, slots) in entries {
        let mut c = side(image, address)?;
        let ro = image.u64(add(address, 32)?)? & !7;
        c["ivars"] = json!(ivars(image, image.u64(add(ro, 48)?)?)?);
        c["metaclass"] = side(image, image.u64(address)?)?;
        c["class_list_slots"] = json!(slots);
        names.insert(format!("{address:#x}"), c["name"].clone());
        classes.push(c);
    }
    for c in &mut classes {
        c["superclass"] = c["superclass_address"]
            .as_str()
            .and_then(|s| names.get(s))
            .cloned()
            .unwrap_or(Value::Null);
    }
    let mut result = json!({"class_count":classes.len()});
    result["classes"] = Value::Array(classes);
    Ok(result)
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn layout_runs_termination_and_bounds() {
        let mut data = vec![0u8; 0x200];
        data[..4].copy_from_slice(&0xfeedfacfu32.to_le_bytes());
        data[16..20].copy_from_slice(&1u32.to_le_bytes());
        data[20..24].copy_from_slice(&152u32.to_le_bytes());
        data[32..36].copy_from_slice(&0x19u32.to_le_bytes());
        data[36..40].copy_from_slice(&152u32.to_le_bytes());
        data[56..64].copy_from_slice(&0x1000u64.to_le_bytes());
        data[64..72].copy_from_slice(&0x200u64.to_le_bytes());
        data[72..80].copy_from_slice(&0u64.to_le_bytes());
        data[80..88].copy_from_slice(&0x200u64.to_le_bytes());
        data[96..100].copy_from_slice(&1u32.to_le_bytes());
        data[104..120].copy_from_slice(b"__objc_const\0\0\0\0");
        data[120..136].copy_from_slice(b"__DATA_CONST\0\0\0\0");
        data[136..144].copy_from_slice(&0x1100u64.to_le_bytes());
        data[144..152].copy_from_slice(&0x100u64.to_le_bytes());
        data[0x100..0x103].copy_from_slice(&[0x02, 0x31, 0]);
        data[0x110] = 0x1f;
        let image = Image::new(&data).unwrap();

        let decoded = layout(&image, 0x1100, 48);
        assert_eq!(decoded["raw_hex"], "023100");
        assert_eq!(decoded["status"], "ok");
        assert_eq!(decoded["runs"][1]["scan_start_word"], 5);
        assert_eq!(layout(&image, 0, 48), Value::Null);
        assert_eq!(layout(&image, 0x1110, 8)["status"], "out_of_bounds");
        assert_eq!(layout(&image, 0x1200, 8)["status"], "unreadable");
    }
}
