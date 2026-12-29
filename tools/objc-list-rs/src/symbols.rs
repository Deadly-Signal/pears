// SPDX-License-Identifier: MIT
//! Defined Objective-C class symbols in extracted 64-bit Mach-O files.
use std::collections::{BTreeSet, HashMap};

pub const CLASS_PREFIX: &str = "_OBJC_CLASS_$_";
pub const CATEGORY_PREFIX: &str = "__OBJC_$_CATEGORY_";
pub type ClassSymbols = HashMap<u64, BTreeSet<String>>;

/// Find defined nlist symbols in a rebased extracted image.
pub fn named_symbols(data: &[u8], wanted: &[&str]) -> Result<HashMap<String, u64>, String> {
    crate::macho::sections(data)?;
    let word = |offset: usize| u32::from_le_bytes(data[offset..offset + 4].try_into().unwrap());
    let mut command = 32;
    let mut result = HashMap::new();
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
                if entry[4] & 0xe0 != 0 || entry[4] & 0x0e != 0x0e {
                    continue;
                }
                let index = u32::from_le_bytes(entry[..4].try_into().unwrap()) as usize;
                let rest = names
                    .get(index..)
                    .ok_or("symbol string index outside table")?;
                let end = rest
                    .iter()
                    .position(|&b| b == 0)
                    .ok_or("unterminated symbol name")?;
                for name in wanted {
                    if &rest[..end] == name.as_bytes() {
                        let address = u64::from_le_bytes(entry[8..16].try_into().unwrap());
                        if result.insert((*name).to_owned(), address).is_some() {
                            return Err(format!("duplicate symbol {name}"));
                        }
                    }
                }
            }
        }
        command += size;
    }
    Ok(result)
}

pub fn extend_class_symbols(data: &[u8], symbols: &mut ClassSymbols) -> Result<(), String> {
    extend_prefixed_symbols(data, CLASS_PREFIX, symbols)
}

pub fn extend_prefixed_symbols(
    data: &[u8],
    prefix: &str,
    symbols: &mut ClassSymbols,
) -> Result<(), String> {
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
                if name.starts_with(prefix.as_bytes()) && name.len() > prefix.len() {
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
