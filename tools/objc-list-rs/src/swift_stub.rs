// SPDX-License-Identifier: MIT
//! Conservative Swift class-stub descriptor discovery for x86-64 caches.
//!
//! This recognizes only the verified initializer/accessor instruction shapes
//! used by the Python reference and resolves module/class/struct/enum context
//! chains. It never executes code or attempts Swift name demangling.

use crate::cache::Cache;
use serde_json::{json, Value};
use std::convert::TryInto;

const CALL_INIT_PREFIX: &[u8] = b"\x55\x48\x89\xe5\x31\xc0\x89\xc7\xe8";
const CALL_INIT_SUFFIX: &[u8] = b"\x5d\xc3";
const METADATA_HEAD: &[u8] = b"\x55\x48\x89\xe5\x48\x83\xec\x20\x48\x89\x7d\xe8\x48\x8b\x05";
const METADATA_A_MID: &[u8] =
    b"\x31\xc9\x89\xca\x48\x83\xf8\x00\x48\x89\x45\xf0\x48\x89\x55\xf8\x75\x18\x48\x8b\x7d\xe8\x48\x8d\x35";
const METADATA_A_TAIL: &[u8] =
    b"\x48\x89\x45\xf0\x48\x89\x55\xf8\x48\x8b\x45\xf0\x48\x8b\x55\xf8\x48\x83\xc4\x20\x5d\xc3";
const METADATA_B_MID: &[u8] =
    b"\x31\xc9\x89\xca\x48\x85\xc0\x48\x89\x45\xf0\x48\x89\x55\xf8\x75\x1c\xeb\x00\x48\x8b\x7d\xe8\x48\x8d\x35";
const METADATA_B_TAIL: &[u8] =
    b"\x48\x89\x45\xf0\x48\x89\x55\xf8\xeb\x00\x48\x8b\x45\xf0\x48\x8b\x55\xf8\x48\x83\xc4\x20\x5d\xc3";

fn i32_at(data: &[u8], offset: usize) -> Result<i32, String> {
    let bytes: [u8; 4] = data
        .get(offset..offset.checked_add(4).ok_or("offset overflow")?)
        .ok_or("short instruction")?
        .try_into()
        .map_err(|_| "short instruction")?;
    Ok(i32::from_le_bytes(bytes))
}

fn add_rel(base: u64, displacement: i32) -> Result<u64, String> {
    if displacement >= 0 {
        base.checked_add(displacement as u64)
            .ok_or_else(|| "relative address overflow".into())
    } else {
        base.checked_sub(displacement.unsigned_abs() as u64)
            .ok_or_else(|| "relative address underflow".into())
    }
}

fn metadata_accessor_descriptor(cache: &Cache, accessor: u64) -> Result<Option<u64>, String> {
    let code = cache.read(accessor, 0x4e)?;
    if code.get(..0x0f) == Some(METADATA_HEAD)
        && code.get(0x13..0x2c) == Some(METADATA_A_MID)
        && code.get(0x30) == Some(&0xe8)
        && code.get(0x35..0x4b) == Some(METADATA_A_TAIL)
    {
        return Ok(Some(add_rel(accessor + 0x30, i32_at(&code, 0x2c)?)?));
    }
    if code.get(..0x0f) == Some(METADATA_HEAD)
        && code.get(0x13..0x2d) == Some(METADATA_B_MID)
        && code.get(0x31) == Some(&0xe8)
        && code.get(0x36..0x4e) == Some(METADATA_B_TAIL)
    {
        return Ok(Some(add_rel(accessor + 0x31, i32_at(&code, 0x2d)?)?));
    }
    Ok(None)
}

fn recognize_descriptor(cache: &Cache, initializer: u64) -> Result<Option<(u64, u64)>, String> {
    if initializer == 0 {
        return Ok(None);
    }
    let code = cache.read(initializer, 12)?;
    let (accessor, descriptor) = if code.get(..8) == Some(b"\x55\x48\x89\xe5\x31\xff\x5d\xe9") {
        // push rbp; mov rbp,rsp; xor edi,edi; pop rbp; jmp rel32
        let accessor = add_rel(
            initializer.checked_add(12).ok_or("address overflow")?,
            i32_at(&code, 8)?,
        )?;
        let code = cache.read(accessor, 19)?;
        let descriptor = if code.get(..3) == Some(b"\x48\x8d\x35")
            && code.get(7..10) == Some(b"\x48\x8d\x15")
            && code.get(14) == Some(&0xe9)
        {
            add_rel(accessor + 14, i32_at(&code, 10)?)?
        } else {
            let code = cache.read(accessor, 33)?;
            if code.get(..3) != Some(b"\x48\x8b\x05")
                || code.get(7..20) != Some(b"\x48\x85\xc0\x74\x03\x31\xd2\xc3\x55\x48\x89\xe5\x48")
                || code.get(20..22) != Some(b"\x8d\x35")
                || code.get(26) != Some(&0xe8)
                || code.get(31..33) != Some(CALL_INIT_SUFFIX)
            {
                return Ok(None);
            }
            add_rel(accessor + 26, i32_at(&code, 22)?)?
        };
        (accessor, descriptor)
    } else if code.get(..9) == Some(CALL_INIT_PREFIX) {
        let code = cache.read(initializer, 15)?;
        if code.get(13..15) != Some(CALL_INIT_SUFFIX) {
            return Ok(None);
        }
        let accessor = add_rel(initializer + 13, i32_at(&code, 9)?)?;
        let Some(descriptor) = metadata_accessor_descriptor(cache, accessor)? else {
            return Ok(None);
        };
        (accessor, descriptor)
    } else {
        return Ok(None);
    };

    let raw = cache.read(descriptor, 16)?;
    let flags = u32::from_le_bytes(raw[0..4].try_into().map_err(|_| "short descriptor")?);
    let parent = i32::from_le_bytes(raw[4..8].try_into().map_err(|_| "short descriptor")?);
    let name = i32::from_le_bytes(raw[8..12].try_into().map_err(|_| "short descriptor")?);
    let access = i32::from_le_bytes(raw[12..16].try_into().map_err(|_| "short descriptor")?);
    if flags & 0x1f != 16
        || flags & 0x80 != 0
        || flags & 0xff00 != 0
        || parent == 0
        || name == 0
        || access == 0
        || add_rel(
            descriptor.checked_add(12).ok_or("address overflow")?,
            access,
        )? != accessor
    {
        return Ok(None);
    }
    Ok(Some((descriptor, accessor)))
}

/// Return a verified module-qualified nominal Swift name, or JSON null.
pub fn descriptor_name(cache: &Cache, initializer: u64) -> Value {
    let Ok(Some((descriptor, accessor))) = recognize_descriptor(cache, initializer) else {
        return Value::Null;
    };
    let Ok(mut result) = crate::swift_context::nominal_context(cache, descriptor) else {
        return Value::Null;
    };
    if let Some(object) = result.as_object_mut() {
        object.insert(
            "descriptor_address".into(),
            json!(format!("0x{descriptor:x}")),
        );
        object.insert("accessor_address".into(), json!(format!("0x{accessor:x}")));
        object.insert(
            "source".into(),
            json!("swift_class_descriptor_x86_64_thunk"),
        );
    }
    result
}

/// Preserve recognized descriptors even when their context cannot be named.
pub fn descriptor_details(cache: &Cache, initializer: u64) -> Value {
    let Ok(Some((descriptor, accessor))) = recognize_descriptor(cache, initializer) else {
        return Value::Null;
    };
    let mut details = json!({
        "descriptor_address": format!("{descriptor:#x}"),
        "accessor_address": format!("{accessor:#x}"),
        "source": "swift_class_descriptor_x86_64_thunk",
    });
    match crate::swift_context::context_chain(cache, descriptor) {
        Ok(chain) => {
            details["context_status"] = json!(if chain["nominal"] == true {
                "nominal"
            } else {
                "non_nominal"
            });
            details["context_chain"] = chain;
        }
        Err(error) => {
            details["context_status"] = json!("unresolved");
            details["context_chain"] = Value::Null;
            details["context_error"] = json!(error);
        }
    }
    details
}
