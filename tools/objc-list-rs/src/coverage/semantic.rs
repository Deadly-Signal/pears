// SPDX-License-Identifier: MIT
//! Decode one readable root at a time, discarding bulky nested JSON.
use super::nested::Audit;
use crate::{cache::Cache, categories, methods, properties, protocols, swift_stub};
use serde_json::{json, Value};

type Outcome = Result<(&'static str, Option<Value>), String>;

fn named(name: &Value) -> Result<(), String> {
    if name.as_str().unwrap_or_default().is_empty() {
        return Err("missing name".into());
    }
    Ok(())
}

// Follow ivar offset cells and optional strings without assuming the
// compiler supplied an encoding for every Swift field.
fn ivars(cache: &Cache, list: u64, audit: &mut Audit) -> Result<(), String> {
    if list == 0 {
        return Ok(());
    }
    let header = cache.read(list, 8)?;
    let stride = u32::from_le_bytes(header[..4].try_into().unwrap()) as u64;
    let count = u32::from_le_bytes(header[4..].try_into().unwrap()) as u64;
    if stride < 32 {
        return Err("short ivar stride".into());
    }
    let base = list.checked_add(8).ok_or("ivar base overflow")?;
    base.checked_add(count * stride)
        .ok_or("ivar range overflow")?;
    for i in 0..count {
        let entry = base + i * stride;
        cache.read(entry, 32)?;
        let cell = cache.pointer(entry)?;
        if cell != 0 {
            cache.read(cell, 4)?;
        }
        let name = cache.string_bytes(cache.pointer(entry + 8)?)?;
        let raw = cache.ivar_encoding(cache.pointer(entry + 16)?)?;
        audit.encoding(
            "ivar",
            raw.as_deref().map(crate::json_text::decode).as_deref(),
            false,
            ||json!({"entry":format!("{entry:#x}"),"name":name.as_deref().map(crate::json_text::decode)}),
        );
    }
    Ok(())
}

fn side(cache: &Cache, address: u64, meta: bool, audit: &mut Audit) -> Result<(), String> {
    audit.owner = address;
    cache.read(address, 40)?;
    let ro = cache.pointer(address + 32)? & 0x0000_7fff_ffff_fff8;
    let bytes = cache.read(ro, 72)?;
    if (bytes[0] & 1 != 0) != meta {
        return Err("unexpected RO_META flag".into());
    }
    named(&json!(categories::objc_class_name(cache, address)?))?;
    if !meta {
        let size = u32::from_le_bytes(bytes[8..12].try_into().unwrap());
        for (kind, off) in [("strong_layout", 16), ("weak_layout", 56)] {
            let ptr = cache.pointer(ro + off)?;
            let layout =
                crate::json_inventory::layout_with(ptr, size, |a| cache.read(a, 1).map(|b| b[0]));
            audit.record(
                kind,
                layout["status"].as_str().unwrap_or("absent"),
                layout["address"].as_str(),
            );
        }
    }
    ivars(cache, cache.pointer(ro + 48)?, audit).map_err(|e| format!("ivars: {e}"))?;
    audit.methods(
        &methods::decode(cache, cache.pointer(ro + 32)?, false)
            .map_err(|e| format!("methods: {e}"))?,
    );
    protocols::references(cache, cache.pointer(ro + 40)?).map_err(|e| format!("adoptions: {e}"))?;
    audit.properties(
        &properties::decode(cache, cache.pointer(ro + 64)?)
            .map_err(|e| format!("properties: {e}"))?,
    );
    Ok(())
}

fn stub(cache: &Cache, address: u64) -> Outcome {
    let bytes = cache.read(address, 16)?;
    let marker = u64::from_le_bytes(bytes[..8].try_into().unwrap());
    if !(1..=15).contains(&marker) {
        return Err("invalid stub marker".into());
    }
    let detail = swift_stub::descriptor_details(cache, cache.pointer(address + 8)?);
    match detail["context_status"].as_str() {
        Some("nominal") => Ok(("nominal", None)),
        Some("non_nominal") => {
            let contexts = detail["context_chain"]["contexts"]
                .as_array()
                .ok_or("missing context chain")?;
            // Anonymous scopes have no guaranteed spelling. Keep their addresses
            // alongside the leaf name instead of manufacturing a runtime name.
            let status = if contexts.iter().any(|c| c["kind"] == "anonymous") {
                "anonymous"
            } else if contexts.iter().any(|c| c["kind"] == "extension") {
                "extension"
            } else {
                "other_non_nominal"
            };
            Ok((status, Some(detail)))
        }
        Some("unresolved") => Err(format!("context: {}", detail["context_error"])),
        _ => Err("unrecognized stub thunk".into()),
    }
}

pub(super) fn check(
    cache: &Cache,
    section: &str,
    target: u64,
    info: Option<u64>,
    audit: &mut Audit,
) -> Outcome {
    match section {
        "__objc_classlist" | "__objc_nlclslist" => {
            side(cache, target, false, audit)?;
            side(cache, cache.pointer(target)?, true, audit)
                .map_err(|e| format!("metaclass: {e}"))?;
        }
        "__objc_catlist" | "__objc_catlist2" | "__objc_nlcatlist" => {
            let bytes = cache.read(info.ok_or("missing image info")?, 8)?;
            if bytes[..4] != [0; 4] {
                return Err("unknown image info version".into());
            }
            let swift = section == "__objc_catlist2";
            let row = categories::category_record(
                cache,
                target,
                bytes[4] & 64 != 0,
                if swift { "swift_stub" } else { "objc" },
                &Default::default(),
            )?;
            named(&row["name"])?;
            audit.record_lists(&row);
            if row["class"]["address"].is_null() {
                return Ok(("null_class_target", Some(row)));
            }
            if swift {
                return stub(cache, cache.pointer(target + 8)?);
            }
            named(&row["class"]["name"])?;
        }
        "__objc_protolist" => {
            let row = protocols::record(cache, target)?;
            named(&row["name"])?;
            audit.record_lists(&row);
        }
        "__objc_stublist" => return stub(cache, target),
        "__objc_protorefs" => named(&protocols::protocol_name(cache, target)?)?,
        "__objc_selrefs" => {
            cache.string_bytes(target)?.ok_or("missing selector")?;
        }
        "__objc_classrefs" | "__objc_superrefs" => {
            named(&json!(categories::objc_class_name(cache, target)?))?
        }
        _ => return Err("unsupported root".into()),
    }
    Ok(("decoded", None))
}
