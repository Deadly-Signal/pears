// SPDX-License-Identifier: MIT
//! Inventory static function tables without invoking their targets.
use crate::{
    cache::Cache,
    images,
    macho::{Image, Routine, Section},
};
use serde_json::{json, Value};

#[derive(Clone, Copy)]
enum Encoding {
    Offset,
    Pointer,
}

fn format(section: &Section) -> Option<(&'static str, Encoding)> {
    // objc4's markgc clears the original section type for libobjc's own arrays.
    match (
        section.segment.as_str(),
        section.name.as_str(),
        section.flags & 0xff,
    ) {
        ("__TEXT", "__objc_init_offs", _) => Some(("objc_initializer", Encoding::Offset)),
        (segment, "__objc_init_func", _) if segment.starts_with("__DATA") => {
            Some(("objc_initializer", Encoding::Pointer))
        }
        (segment, "__objc_term_func", _) if segment.starts_with("__DATA") => {
            Some(("objc_terminator", Encoding::Pointer))
        }
        (_, _, 0x16) => Some(("initializer", Encoding::Offset)),
        (_, _, 0x09) => Some(("initializer", Encoding::Pointer)),
        (_, _, 0x0a) => Some(("terminator", Encoding::Pointer)),
        _ => None,
    }
}

fn decode_sections(
    sections: &[Section],
    header: u64,
    mut read_offset: impl FnMut(u64) -> Result<u32, String>,
    mut read_pointer: impl FnMut(u64) -> Result<(u64, u64), String>,
) -> Result<Vec<Value>, String> {
    let mut records = Vec::new();
    for section in sections {
        let Some((kind, encoding)) = format(section) else {
            continue;
        };
        let (width, encoding_name) = match encoding {
            Encoding::Offset => (4, "image_offset"),
            Encoding::Pointer => (8, "pointer"),
        };
        let label = format!("{},{}", section.segment, section.name);
        if section.size % width != 0 || (section.size != 0 && section.address % width != 0) {
            return Err(format!("invalid function table size or alignment: {label}"));
        }
        section
            .address
            .checked_add(section.size)
            .ok_or("function table range overflow")?;
        let mut slots = Vec::new();
        for offset in (0..section.size).step_by(width as usize) {
            let slot = section.address + offset;
            let (raw, address) = match encoding {
                Encoding::Offset => {
                    let raw = u64::from(read_offset(slot)?);
                    let target = header
                        .checked_add(raw)
                        .ok_or("initializer offset overflow")?;
                    (raw, Some(target))
                }
                Encoding::Pointer => {
                    let (raw, target) = read_pointer(slot)?;
                    (raw, (target != 0).then_some(target))
                }
            };
            slots.push(json!({
                "slot_address":format!("{slot:#x}"), "raw":format!("{raw:#x}"),
                "address":address.map(|target| format!("{target:#x}")),
            }));
        }
        records.push(json!({
            "kind":kind, "encoding":encoding_name, "section":label,
            "address":format!("{:#x}",section.address), "slots":slots,
        }));
    }
    Ok(records)
}

/// Preserve linked `-init` routines in load-command order.
///
/// `LC_ROUTINES_64` targets are absolute unslid addresses and have no table
/// slot. Its init module is retained separately from the routine address.
fn decode_routines(routines: &[Routine], header: u64) -> Result<Vec<Value>, String> {
    routines
        .iter()
        .map(|routine| {
            let command = header
                .checked_add(routine.command_offset as u64)
                .ok_or("load-command address overflow")?;
            if routine.init_address == 0 {
                return Err("null LC_ROUTINES_64 initializer".into());
            }
            Ok(json!({
                "kind":"routine_initializer", "encoding":"absolute_address",
                "command":"LC_ROUTINES_64", "command_address":format!("{command:#x}"),
                "raw":format!("{:#x}", routine.init_address),
                "address":format!("{:#x}", routine.init_address),
                "init_module":format!("{:#x}", routine.init_module),
            }))
        })
        .collect()
}

pub fn extracted(image: &Image<'_>) -> Result<Value, String> {
    let header = image.header_address()?;
    let routines = decode_routines(&image.routines, header)?;
    let records = decode_sections(
        &image.sections,
        header,
        |slot| image.u32(slot),
        |slot| {
            let value = image.u64(slot)?;
            Ok((value, value))
        },
    )?;
    Ok(json!({"image_address":format!("{header:#x}"),
        "routines":routines,"sections":records}))
}

pub fn survey(cache: &Cache, path: Option<&str>) -> Result<Value, String> {
    let mut result = Vec::new();
    let mut found = false;
    for (header, names) in images::paths(cache)? {
        if path.is_some_and(|path| !names.iter().any(|name| name == path)) {
            continue;
        }
        found = true;
        let layout = cache.image_layout(header)?;
        let routines = decode_routines(&layout.routines, header)?;
        let records = decode_sections(
            &layout.sections,
            header,
            |slot| Ok(u32::from_le_bytes(cache.read(slot, 4)?.try_into().unwrap())),
            |slot| {
                let raw = u64::from_le_bytes(cache.read(slot, 8)?.try_into().unwrap());
                Ok((raw, cache.pointer(slot)?))
            },
        )?;
        if path.is_some() || !records.is_empty() || !routines.is_empty() {
            result.push(json!({
                "image_address":format!("{header:#x}"), "paths":names,
                "routines":routines, "sections":records,
            }));
        }
    }
    if let Some(path) = path.filter(|_| !found) {
        return Err(format!("cache image not found: {path}"));
    }
    Ok(Value::Array(result))
}
