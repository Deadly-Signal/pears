// SPDX-License-Identifier: MIT
//! Cache-side checks of literal record geometry and class fixups.
use crate::{cache::Cache, categories, macho::Section};
use serde_json::{json, Value};
use std::collections::BTreeMap;

#[derive(Default)]
pub(super) struct Audit {
    counts: BTreeMap<String, [u64; 2]>,
    findings: Vec<Value>,
    vectors: u64,
    pointer_slots: u64,
    data_bytes: u64,
}

impl Audit {
    pub fn check(&mut self, cache: &Cache, section: &Section, sections: &[Section], image: u64) {
        let (stride, expected) = match section.name.as_str() {
            "__objc_intobj" => (24, "NSConstantIntegerNumber"),
            "__objc_floatobj" => (16, "NSConstantFloatNumber"),
            "__objc_doubleobj" => (16, "NSConstantDoubleNumber"),
            "__objc_arrayobj" => (24, "NSConstantArray"),
            "__objc_dictobj" => (40, "NSConstantDictionary"),
            "__objc_dateobj" => (16, "NSConstantDate"),
            "__objc_dataobj" => (24, "NSConstantData"),
            _ => return,
        };
        let name = &section.name;
        if section.size % stride != 0 || section.address.checked_add(section.size).is_none() {
            self.findings.push(json!({"image":format!("{image:#x}"),"section":name,
                "address":format!("{:#x}",section.address),"error":"invalid literal section size or range"}));
            return;
        }
        let counts = self.counts.entry(name.clone()).or_default();
        for offset in (0..section.size).step_by(stride as usize) {
            let address = section.address + offset;
            let mut observed = (0u64, 0u64, 0u64);
            let result = (|| {
                cache.read(address, stride as usize)?;
                let isa = cache.pointer(address)?;
                let actual = categories::objc_class_name(cache, isa)?;
                if actual.as_deref() != Some(expected) {
                    return Err(format!("expected {expected}, found {actual:?} at {isa:#x}"));
                }
                let span = |name: &str, pointer: u64, length: u64| -> Result<(), String> {
                    if length == 0 {
                        return Ok(());
                    }
                    let end = pointer
                        .checked_add(length)
                        .ok_or("literal range overflow")?;
                    if !sections.iter().any(|s| {
                        s.name == name
                            && (s.segment.starts_with("__DATA")
                                || (name == "__objc_databytes" && s.segment.starts_with("__TEXT")))
                            && pointer >= s.address
                            && s.address
                                .checked_add(s.size)
                                .is_some_and(|limit| end <= limit)
                    }) {
                        return Err(format!("invalid {name} range at {pointer:#x}"));
                    }
                    cache.read(
                        pointer,
                        usize::try_from(length).map_err(|_| "literal range too large")?,
                    )?;
                    Ok(())
                };
                match name.as_str() {
                    "__objc_arrayobj" | "__objc_dictobj" => {
                        let dict = name == "__objc_dictobj";
                        let count = u64::from_le_bytes(
                            cache
                                .read(address + if dict { 16 } else { 8 }, 8)?
                                .try_into()
                                .unwrap(),
                        );
                        let length = count.checked_mul(8).ok_or("vector size overflow")?;
                        for off in if dict { &[24u64, 32][..] } else { &[16u64][..] } {
                            let ptr = cache.pointer(address + off)?;
                            if length != 0 && ptr % 8 != 0 {
                                return Err("unaligned literal vector".into());
                            }
                            span("__objc_arraydata", ptr, length)?;
                            for index in 0..count {
                                cache.pointer(ptr + index * 8)?;
                            }
                            observed.0 += 1;
                            observed.1 = observed
                                .1
                                .checked_add(count)
                                .ok_or("pointer count overflow")?;
                        }
                    }
                    "__objc_dataobj" => {
                        let length =
                            u64::from_le_bytes(cache.read(address + 8, 8)?.try_into().unwrap());
                        span("__objc_databytes", cache.pointer(address + 16)?, length)?;
                        observed.2 = length;
                    }
                    "__objc_intobj" => {
                        cache.string_bytes(cache.pointer(address + 8)?)?;
                    }
                    _ => {}
                }
                Ok(())
            })();
            counts[0] += 1;
            if let Err(error) = result {
                self.findings
                    .push(json!({"image":format!("{image:#x}"),"section":name,
                    "address":format!("{address:#x}"),"error":error}));
            } else {
                counts[1] += 1;
                self.vectors += observed.0;
                self.pointer_slots += observed.1;
                self.data_bytes += observed.2;
            }
        }
    }

    pub fn report(self) -> Value {
        let counts: BTreeMap<_, _> = self
            .counts
            .into_iter()
            .map(|(name, [records, valid])| {
                (name, json!({"records":records,"valid_headers":valid}))
            })
            .collect();
        json!({"counts":counts,"findings":self.findings,"checked_vectors":self.vectors,
            "checked_pointer_slots":self.pointer_slots,"checked_data_bytes":self.data_bytes})
    }
}
