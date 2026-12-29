// SPDX-License-Identifier: MIT
//! Inspect libobjc's cache-specific runtime sections without guessing layouts.
use crate::{cache::Cache, images};
use serde_json::{json, Value};

/// objc_opt_pointerlist_t begins with the protocol class pointer.
fn word_role(name: &str, offset: u64) -> Option<&'static str> {
    match (name, offset) {
        ("__objc_opt_ptrs", 0) => Some("protocol_class"),
        ("__objc_msg_break", offset) if offset % 16 == 0 => Some("instruction_address"),
        ("__objc_msg_break", _) => Some("breakpoint_type"),
        _ => None,
    }
}

/// The first zero instruction address terminates the debugger's pair list.
fn breakpoints(pairs: &[(u64, u64, u64)]) -> Value {
    let mut entries = Vec::new();
    let mut terminator = None;
    for (index, &(slot, address, kind)) in pairs.iter().enumerate() {
        if address == 0 {
            terminator = Some(index);
            break;
        }
        let label = match kind {
            1 => Some("enter"),
            2 => Some("fast_exit"),
            3 => Some("slow_exit"),
            4 => Some("nil_exit"),
            _ => None,
        };
        entries.push(json!({"slot_address":format!("{slot:#x}"),
            "instruction_address":format!("{address:#x}"), "type":kind, "type_name":label}));
    }
    json!({"entries":entries, "terminated":terminator.is_some(),
        "trailing_pairs":terminator.map(|index| pairs.len() - index - 1)})
}

pub fn decode(cache: &Cache) -> Result<Value, String> {
    let (header, paths) = images::paths(cache)?
        .into_iter()
        .find(|(_, paths)| paths.iter().any(|p| p == "/usr/lib/libobjc.A.dylib"))
        .ok_or("libobjc image not found")?;
    let mut records = Vec::new();
    for section in cache.image_layout(header)?.sections {
        let name = section.name.as_str();
        if !matches!(
            name,
            "__objc_scoffs" | "__objc_msg_break" | "__objc_opt_ptrs"
        ) {
            continue;
        }
        if section.size % 8 != 0 {
            return Err(format!("invalid {name} section size"));
        }
        let mut words = Vec::new();
        let mut pairs = Vec::new();
        let mut last_address = 0;
        for offset in (0..section.size).step_by(8) {
            let slot = section
                .address
                .checked_add(offset)
                .ok_or("section overflow")?;
            let raw = u64::from_le_bytes(cache.read(slot, 8)?.try_into().unwrap());
            if name == "__objc_msg_break" {
                if offset % 16 == 0 {
                    last_address = cache.pointer(slot)?;
                } else {
                    pairs.push((slot - 8, last_address, raw));
                }
            }
            let resolved =
                if name == "__objc_opt_ptrs" || (name == "__objc_msg_break" && offset % 16 == 0) {
                    Some(format!("{:#x}", cache.pointer(slot)?))
                } else {
                    None
                };
            words.push(json!({"slot_address":format!("{slot:#x}"),
                "raw":format!("{raw:#x}"), "resolved_pointer":resolved,
                "role":word_role(name, offset)}));
        }
        if name == "__objc_msg_break" && section.size % 16 != 0 {
            return Err("invalid __objc_msg_break record size".into());
        }
        let mut record = json!({"section":name, "segment":section.segment,
            "address":format!("{:#x}", section.address), "words":words});
        if name == "__objc_msg_break" {
            record["breakpoints"] = breakpoints(&pairs);
        }
        records.push(record);
    }
    Ok(json!({"image_address":format!("{header:#x}"), "paths":paths, "sections":records}))
}

#[cfg(test)]
mod tests {
    use super::{breakpoints, word_role};
    use serde_json::json;

    #[test]
    fn known_roles_do_not_label_unknown_words() {
        assert_eq!(word_role("__objc_opt_ptrs", 0), Some("protocol_class"));
        assert_eq!(word_role("__objc_opt_ptrs", 8), None);
        assert_eq!(word_role("__objc_scoffs", 0), None);
        assert_eq!(
            word_role("__objc_msg_break", 16),
            Some("instruction_address")
        );
        assert_eq!(word_role("__objc_msg_break", 24), Some("breakpoint_type"));
    }

    #[test]
    fn messenger_pairs_preserve_types_and_termination() {
        let result = breakpoints(&[
            (0x100, 0x123, 1),
            (0x110, 0x456, 77),
            (0x120, 0, 0),
            (0x130, 0x999, 2),
        ]);
        assert_eq!(
            result,
            json!({
                "entries":[
                    {"slot_address":"0x100", "instruction_address":"0x123", "type":1, "type_name":"enter"},
                    {"slot_address":"0x110", "instruction_address":"0x456", "type":77, "type_name":null}
                ], "terminated":true, "trailing_pairs":1
            })
        );
        assert_eq!(breakpoints(&[(0x100, 0x123, 4)])["terminated"], false);
    }
}
