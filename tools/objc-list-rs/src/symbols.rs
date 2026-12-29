// SPDX-License-Identifier: MIT
//! Defined Objective-C class symbols in extracted 64-bit Mach-O files.
use std::collections::{BTreeSet, HashMap};

pub const CLASS_PREFIX: &str = "_OBJC_CLASS_$_";
pub type ClassSymbols = HashMap<u64, BTreeSet<String>>;

pub fn extend_class_symbols(data: &[u8], symbols: &mut ClassSymbols) -> Result<(), String> {
    // Validate the load commands before iterating over their offsets below.
    crate::macho::sections(data)?;
    let word = |offset: usize| u32::from_le_bytes(data[offset..offset + 4].try_into().unwrap());
    let mut command = 32;
    let mut found = false;
    for _ in 0..word(16) {
        let size = word(command + 4) as usize;
        if word(command) == 2 {
            if found || size < 24 {
                return Err("invalid or duplicate symbol table command".into());
            }
            found = true;
            let table = word(command + 8) as usize;
            let count = word(command + 12) as usize;
            let strings = word(command + 16) as usize;
            let length = word(command + 20) as usize;
            let rows = table
                .checked_add(count.checked_mul(16).ok_or("symbol table overflow")?)
                .and_then(|end| data.get(table..end))
                .ok_or("symbol table outside Mach-O")?;
            let names = strings
                .checked_add(length)
                .and_then(|end| data.get(strings..end))
                .ok_or("symbol table outside Mach-O")?;
            for entry in rows.chunks_exact(16) {
                let index = u32::from_le_bytes(entry[..4].try_into().unwrap()) as usize;
                let kind = entry[4];
                if kind & 0xe0 != 0 || kind & 0x0e != 0x0e || index == 0 {
                    continue;
                }
                let rest = names
                    .get(index..)
                    .filter(|rest| !rest.is_empty())
                    .ok_or("symbol string index outside table")?;
                let end = rest
                    .iter()
                    .position(|&byte| byte == 0)
                    .ok_or("unterminated symbol name")?;
                let name = &rest[..end];
                if name.starts_with(CLASS_PREFIX.as_bytes()) && name.len() > CLASS_PREFIX.len() {
                    let name = crate::json_text::decode(name);
                    let address = u64::from_le_bytes(entry[8..].try_into().unwrap());
                    symbols.entry(address).or_default().insert(name);
                }
            }
        }
        command += size;
    }
    Ok(())
}
