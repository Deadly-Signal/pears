// SPDX-License-Identifier: MIT
//! Legacy message references and executable runtime marker sections.
use crate::{json_text, macho::Image};
use serde_json::{json, Value};

pub fn decode(image: &Image<'_>) -> Result<Value, String> {
    let mut markers = Vec::new();
    let mut references = Vec::new();
    for section in &image.sections {
        if !section.segment.starts_with("__DATA") {
            continue;
        }
        match section.name.as_str() {
            "__objc_rawisa" | "__objc_fork_ok" => {
                markers.push(
                    json!({"section":format!("{},{}",section.segment,section.name),
                    "address":format!("{:#x}",section.address), "size":section.size}),
                );
            }
            "__objc_msgrefs" => {
                if section.size % 16 != 0 {
                    return Err("invalid __objc_msgrefs section size".into());
                }
                for offset in (0..section.size).step_by(16) {
                    let slot = section
                        .address
                        .checked_add(offset)
                        .ok_or("section overflow")?;
                    let messenger = image.u64(slot)?;
                    let selector = image.u64(slot.checked_add(8).ok_or("section overflow")?)?;
                    // The selector can be external in a rebased image. Do not
                    // invent a name if it lies outside this image.
                    let selector_name = image
                        .string(selector)
                        .ok()
                        .flatten()
                        .map(|name| json_text::decode(&name));
                    references.push(json!({"slot_address":format!("{slot:#x}"),
                        "messenger":format!("{messenger:#x}"), "selector":format!("{selector:#x}"),
                        "selector_name":selector_name}));
                }
            }
            _ => {}
        }
    }
    Ok(json!({"markers":markers,"message_references":references}))
}
