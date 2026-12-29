// SPDX-License-Identifier: MIT
//! Decode static boxed Objective-C number objects from rebased images.

use crate::{cache::Cache, literal_value, macho::Image};
use serde_json::{json, Map, Value};

const FORMATS: &[(&str, usize, &str, char)] = &[
    ("__objc_intobj", 24, "NSConstantIntegerNumber", 'q'),
    ("__objc_floatobj", 16, "NSConstantFloatNumber", 'f'),
    ("__objc_doubleobj", 16, "NSConstantDoubleNumber", 'd'),
];

fn hex(value: u64) -> String {
    format!("{value:#x}")
}

/// Return the same per-object metadata rows emitted by Python `numbers()`.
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
    for section in &image.sections {
        if !section.segment.starts_with("__DATA") {
            continue;
        }
        let Some((_, stride, expected, code)) =
            FORMATS.iter().find(|(name, _, _, _)| section.name == *name)
        else {
            continue;
        };
        if section.size % *stride as u64 != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        let end = section
            .address
            .checked_add(section.size)
            .ok_or("section overflow")?;
        let mut address = section.address;
        while address < end {
            let raw = image.read(address, *stride)?;
            let isa = u64::from_le_bytes(raw[..8].try_into().unwrap());
            let mut row = Map::new();
            row.insert(
                "section".into(),
                json!(format!("{},{}", section.segment, section.name)),
            );
            row.insert("address".into(), json!(hex(address)));
            row.insert("isa_address".into(), json!(hex(isa)));
            row.insert("raw_hex".into(), json!(literal_value::bytes_hex(raw)));

            let decoded = (|| -> Result<(), String> {
                if crate::categories::objc_class_name(cache, isa)?.as_deref() != Some(*expected) {
                    return Err(format!("expected {expected} at isa {isa:#x}"));
                }
                row.insert("class_name".into(), json!(expected));
                if *code == 'q' {
                    let encoding = u64::from_le_bytes(raw[8..16].try_into().unwrap());
                    row.insert("encoding_address".into(), json!(hex(encoding)));
                    let encoding_string = match cache.string_bytes(encoding)? {
                        None => Value::Null,
                        Some(bytes) => {
                            json!(crate::json_text::decode(&bytes))
                        }
                    };
                    row.insert("encoding".into(), encoding_string);
                    row.insert(
                        "signed_storage".into(),
                        json!(i64::from_le_bytes(raw[16..24].try_into().unwrap())),
                    );
                } else {
                    let value = if *code == 'f' {
                        f64::from(f32::from_le_bytes(raw[8..12].try_into().unwrap()))
                    } else {
                        f64::from_le_bytes(raw[8..16].try_into().unwrap())
                    };
                    row.insert("value".into(), literal_value::float(value));
                }
                Ok(())
            })();
            if let Err(error) = decoded {
                row.insert("error".into(), json!(error));
            }
            emit(Value::Object(row))?;
            address = address
                .checked_add(*stride as u64)
                .ok_or("section overflow")?;
        }
    }
    Ok(())
}
