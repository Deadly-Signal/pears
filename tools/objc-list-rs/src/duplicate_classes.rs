// SPDX-License-Identifier: MIT
//! Executable-only duplicate-class declarations from objc-abi.h.
use crate::{json_text, macho::Image};
use serde_json::{json, Value};

fn record(bytes: &[u8], address: u64) -> Result<Value, String> {
    if bytes.len() != 72 {
        return Err("invalid duplicate class record size".into());
    }
    let version = u32::from_le_bytes(bytes[0..4].try_into().unwrap());
    let flags = u32::from_le_bytes(bytes[4..8].try_into().unwrap());
    let name = &bytes[8..72];
    let end = name.iter().position(|b| *b == 0);
    Ok(
        json!({"address":format!("{address:#x}"), "version":version, "flags":flags,
        "name":json_text::decode(&name[..end.unwrap_or(64)]),
        "name_terminated":end.is_some()}),
    )
}

pub fn decode(image: &Image<'_>) -> Result<Value, String> {
    let mut sections = Vec::new();
    for section in &image.sections {
        if !section.segment.starts_with("__DATA") || section.name != "__objc_dupclass" {
            continue;
        }
        if section.size % 8 != 0 {
            return Err("invalid __objc_dupclass section size".into());
        }
        let mut entries = Vec::new();
        for offset in (0..section.size).step_by(8) {
            let slot = section
                .address
                .checked_add(offset)
                .ok_or("section overflow")?;
            let address = image.u64(slot)?;
            let value = if address == 0 {
                Value::Null
            } else {
                record(image.read(address, 72)?, address)?
            };
            entries.push(json!({"slot_address":format!("{slot:#x}"),
                "target":format!("{address:#x}"), "record":value}));
        }
        sections.push(
            json!({"section":format!("{},{}",section.segment,section.name),
            "address":format!("{:#x}",section.address), "entries":entries}),
        );
    }
    Ok(Value::Array(sections))
}

#[cfg(test)]
mod tests {
    use super::record;
    #[test]
    fn fixed_name_and_unknown_flags_are_preserved() {
        let mut bytes = [0x41; 72];
        bytes[..4].copy_from_slice(&2u32.to_le_bytes());
        bytes[4..8].copy_from_slice(&0x82u32.to_le_bytes());
        let row = record(&bytes, 0x100).unwrap();
        assert_eq!(row["version"], 2);
        assert_eq!(row["flags"], 0x82);
        assert_eq!(row["name"].as_str().unwrap().len(), 64);
        assert_eq!(row["name_terminated"], false);
        bytes[11] = 0;
        assert_eq!(record(&bytes, 0).unwrap()["name"], "AAA");
        assert!(record(&bytes[..71], 0).is_err());
    }
}
