// SPDX-License-Identifier: MIT
//! Decode versioned IMP-cache shared offsets using symbol locations.
use crate::{macho::Image, symbols};
use serde_json::{json, Value};

const VERSION: &str = "_objc_opt_preopt_caches_version";
const OFFSETS: &str = "_objc_opt_offsets";
const NAMES: [&str; 4] = [
    "methodname_start",
    "methodname_end",
    "inlined_methods_start",
    "inlined_methods_end",
];

fn decode_at(
    image: &Image<'_>,
    version_address: u64,
    offsets_address: u64,
) -> Result<Value, String> {
    let section = image
        .sections
        .iter()
        .find(|s| s.name == "__objc_scoffs")
        .ok_or("missing __objc_scoffs")?;
    let end = section
        .address
        .checked_add(section.size)
        .ok_or("section overflow")?;
    for (address, size) in [(version_address, 4), (offsets_address, 32)] {
        if address < section.address || address.checked_add(size).is_none_or(|last| last > end) {
            return Err("scoffs symbol outside section".into());
        }
    }
    let version = image.u32(version_address)?;
    if version != 4 {
        return Err(format!("unsupported scoffs version {version}"));
    }
    let mut entries = Vec::new();
    for (index, name) in NAMES.iter().enumerate() {
        let slot = offsets_address + 8 * index as u64;
        entries.push(json!({"name":name, "slot_address":format!("{slot:#x}"),
            "address":format!("{:#x}", image.u64(slot)?)}));
    }
    Ok(
        json!({"version":version, "version_address":format!("{version_address:#x}"),
        "offsets_address":format!("{offsets_address:#x}"), "entries":entries}),
    )
}

pub fn decode(data: &[u8]) -> Result<Value, String> {
    let image = Image::new(data)?;
    let syms = symbols::named_symbols(data, &[VERSION, OFFSETS])?;
    let version = *syms.get(VERSION).ok_or("missing scoffs version symbol")?;
    let offsets = *syms.get(OFFSETS).ok_or("missing scoffs offsets symbol")?;
    decode_at(&image, version, offsets)
}
