// SPDX-License-Identifier: MIT
//! Conservative decoder for fixed Swift nominal generic signatures.
//!
//! This follows the fixed portions of Swift's GenericContext ABI. It preserves
//! raw fields and reports unknown kinds instead of inferring runtime meaning.

use crate::{cache::Cache, swift_symbolic};
use serde_json::{json, Value};

fn read(cache: &Cache, address: u64, size: usize) -> Result<Vec<u8>, String> {
    let size64 = u64::try_from(size).map_err(|_| "metadata range outside 64-bit address space")?;
    if address.checked_add(size64).is_none() {
        return Err("metadata range outside 64-bit address space".into());
    }
    cache.read(address, size)
}

fn u16_at(cache: &Cache, address: u64) -> Result<u16, String> {
    Ok(u16::from_le_bytes(
        read(cache, address, 2)?
            .try_into()
            .map_err(|_| "short metadata")?,
    ))
}
fn u32_at(cache: &Cache, address: u64) -> Result<u32, String> {
    Ok(u32::from_le_bytes(
        read(cache, address, 4)?
            .try_into()
            .map_err(|_| "short metadata")?,
    ))
}
fn i32_at(cache: &Cache, address: u64) -> Result<i32, String> {
    Ok(i32::from_le_bytes(
        read(cache, address, 4)?
            .try_into()
            .map_err(|_| "short metadata")?,
    ))
}
fn add_rel(base: u64, rel: i32) -> Option<u64> {
    if rel >= 0 {
        base.checked_add(rel as u64)
    } else {
        base.checked_sub(rel.unsigned_abs() as u64)
    }
}
fn addr(value: u64) -> String {
    format!("0x{value:x}")
}

fn symbolic(cache: &Cache, address: u64) -> Result<Value, String> {
    swift_symbolic::decode(cache, address, 4096, 8)
}

fn protocol_validation(cache: &Cache, address: u64, objc: bool) -> Value {
    if objc {
        return match cache.read(address, 8) {
            Ok(_) => json!({"status":"unknown_objc_layout"}),
            Err(_) => json!({"status":"unmapped_target"}),
        };
    }
    let result = (|| -> Result<Value, String> {
        let raw = read(cache, address, 24)?;
        let flags = u32::from_le_bytes(raw[0..4].try_into().map_err(|_| "short descriptor")?);
        let name = i32::from_le_bytes(raw[8..12].try_into().map_err(|_| "short descriptor")?);
        let mut value = json!({"descriptor_flags":format!("{flags:#x}")});
        let status = if flags & 0x1f != 3 {
            "invalid_descriptor_kind"
        } else if flags & 0xff00 != 0 {
            "unknown_descriptor_version"
        } else if name == 0 || add_rel(address + 8, name).is_none() {
            "invalid_name_offset"
        } else {
            match cache.read(add_rel(address + 8, name).unwrap(), 1) {
                Ok(bytes) if bytes.first() != Some(&0) => "validated_fixed_header",
                Ok(_) => "invalid_name",
                Err(_) => "unmapped_name",
            }
        };
        value["status"] = json!(status);
        Ok(value)
    })();
    result.unwrap_or_else(|_| json!({"status":"unmapped_target"}))
}

fn target(cache: &Cache, field: u64, kind: u32, raw: u32) -> Value {
    let signed = raw as i32;
    match kind {
        0 | 3 => {
            let indirect = raw & 1 != 0;
            let offset = signed & if kind == 0 { !3 } else { !1 };
            let mut out = json!({"kind":if kind == 0 {"protocol"} else {"conformance"},
                "indirect":indirect,"address":Value::Null});
            if kind == 0 {
                out["objc"] = json!(raw & 2 != 0);
            }
            if offset == 0 {
                out["status"] = json!("invalid_offset");
                return out;
            }
            let Some(location) = add_rel(field, offset) else {
                out["status"] = json!("invalid_address");
                return out;
            };
            let mut target = location;
            if indirect {
                out["slot_address"] = json!(addr(location));
                match cache.pointer(location) {
                    Ok(value) if value != 0 => target = value,
                    Ok(_) => {
                        out["status"] = json!("null_pointer");
                        return out;
                    }
                    Err(_) => {
                        out["status"] = json!("unmapped_slot");
                        return out;
                    }
                }
            }
            out["address"] = json!(addr(target));
            out["status"] = json!(if indirect {
                "pointer_read"
            } else {
                "address_computed"
            });
            if kind == 0 {
                out["validation"] = protocol_validation(cache, target, raw & 2 != 0);
            }
            out
        }
        1 | 2 | 4 => {
            let Some(location) = add_rel(field, signed).filter(|_| signed != 0) else {
                return json!({"kind":"symbolic_mangled_type","address":Value::Null,
                    "status":if signed == 0 {"invalid_offset"} else {"invalid_address"}});
            };
            json!({"kind":"symbolic_mangled_type","address":addr(location),
                "status":"address_computed","symbolic_name":symbolic(cache, location)
                    .unwrap_or_else(|e| json!({"status":"unavailable","error":e}))})
        }
        31 => json!({"kind":"layout","value":raw}),
        5 => json!({"kind":"inverted_protocols","generic_parameter_index":raw & 0xffff,
            "protocols_raw":format!("{:#x}",raw >> 16)}),
        _ => json!({"kind":"unknown"}),
    }
}

fn requirements(cache: &Cache, address: u64, count: u16) -> Result<Vec<Value>, String> {
    let bytes = usize::from(count)
        .checked_mul(12)
        .ok_or("requirement table overflow")?;
    read(cache, address, bytes)?;
    let mut records = Vec::with_capacity(count as usize);
    for i in 0..u64::from(count) {
        let at = address
            .checked_add(i * 12)
            .ok_or("requirement address overflow")?;
        let flags = u32_at(cache, at)?;
        let rel = i32_at(cache, at + 4)?;
        let raw = u32_at(cache, at + 8)?;
        let subject = if rel == 0 { None } else { add_rel(at + 4, rel) };
        let kind = flags & 0x1f;
        let label = match kind {
            0 => "protocol",
            1 => "same_type",
            2 => "base_class",
            3 => "same_conformance",
            4 => "same_shape",
            5 => "inverted_protocols",
            31 => "layout",
            _ => "unknown",
        };
        records.push(
            json!({"address":addr(at),"flags":format!("{flags:#x}"),"kind":label,
            "kind_raw":kind,"key_argument":flags & 0x80 != 0,"pack_requirement":flags & 0x20 != 0,
            "value_requirement":flags & 0x100 != 0,"subject_address":subject.map(addr),
            "subject_symbolic_name":match subject { Some(a)=>symbolic(cache,a).ok(),None=>None },
            "target_raw":format!("{raw:#x}"),"target":target(cache,at+8,kind,raw)}),
        );
    }
    Ok(records)
}

fn pack_shapes(
    cache: &Cache,
    address: u64,
    params: &[Value],
    reqs: &[Value],
) -> Result<Value, String> {
    read(cache, address, 4)?;
    let count = u16_at(cache, address)?;
    let classes = u16_at(cache, address + 2)?;
    read(
        cache,
        address + 4,
        usize::from(count)
            .checked_mul(8)
            .ok_or("pack shape overflow")?,
    )?;
    let expected = params
        .iter()
        .filter(|p| p["kind_raw"] == 1 && p["key_argument"] == true)
        .count()
        + reqs
            .iter()
            .filter(|r| r["pack_requirement"] == true && r["key_argument"] == true)
            .count();
    let mut records = Vec::new();
    let mut last = [None::<u16>; 2];
    let mut witness = false;
    for i in 0..u64::from(count) {
        let at = address + 4 + i * 8;
        let kind = u16_at(cache, at)?;
        let index = u16_at(cache, at + 2)?;
        let shape = u16_at(cache, at + 4)?;
        let unused = u16_at(cache, at + 6)?;
        let mut issues = Vec::new();
        if shape >= classes {
            issues.push("shape_class_out_of_range");
        }
        if kind == 0 && witness {
            issues.push("metadata_after_witness_table");
        }
        if kind == 1 {
            witness = true;
        }
        if kind <= 1 {
            if last[kind as usize].is_some_and(|v| index < v) {
                issues.push("index_out_of_order");
            }
            last[kind as usize] = Some(index);
        }
        records.push(json!({"address":addr(at),"kind":match kind {0=>"metadata",1=>"witness_table",_=>"unknown"},
            "kind_raw":kind,"index":index,"shape_class":shape,"unused":unused,"invariant_violations":issues}));
    }
    Ok(
        json!({"address":addr(address),"pack_count":count,"shape_class_count":classes,
        "expected_pack_count":expected,"invariant_violations":if usize::from(count)==expected {vec![]} else {vec!["pack_count_mismatch"]},
        "records":records}),
    )
}

fn generic_values(cache: &Cache, address: u64, params: &[Value]) -> Result<Value, String> {
    let count = u32_at(cache, address)?;
    let n = usize::try_from(count).map_err(|_| "value table too large")?;
    read(
        cache,
        address + 4,
        n.checked_mul(4).ok_or("value table overflow")?,
    )?;
    let mut records = Vec::with_capacity(n);
    for i in 0..u64::from(count) {
        let at = address + 4 + i * 4;
        let raw = u32_at(cache, at)?;
        records.push(
            json!({"address":addr(at),"type_raw":raw,"type":if raw==0 {"Int"} else {"unknown"}}),
        );
    }
    let expected = params.iter().filter(|p| p["kind_raw"] == 2).count();
    Ok(
        json!({"address":addr(address),"value_count":count,"expected_value_count":expected,
        "invariant_violations":if n==expected {vec![]} else {vec!["value_count_mismatch"]},"records":records}),
    )
}

fn conditional_requirements(cache: &Cache, address: u64) -> Result<(Value, u64), String> {
    let bits = u16_at(cache, address)?;
    let count = bits.count_ones() as usize;
    read(
        cache,
        address + 2,
        count.checked_mul(2).ok_or("conditional table overflow")?,
    )?;
    let mut counts = Vec::with_capacity(count);
    for i in 0..count {
        counts.push(u16_at(cache, address + 2 + (i as u64) * 2)?);
    }
    if counts.windows(2).any(|w| w[0] > w[1]) {
        return Err("decreasing conditional requirement counts".into());
    }
    let start = (address + 2 + (count as u64) * 2 + 3) & !3;
    let all = requirements(cache, start, counts.last().copied().unwrap_or(0))?;
    let mut groups = Vec::new();
    let mut previous = 0usize;
    for (bit, end) in (0..16)
        .filter(|b| bits & (1 << b) != 0)
        .zip(counts.iter().copied())
    {
        groups.push(
            json!({"protocol_bit":bit,"cumulative_requirement_count":end,
            "requirements":all[previous..usize::from(end)]}),
        );
        previous = usize::from(end);
    }
    let next = start
        .checked_add((all.len() as u64) * 12)
        .ok_or("conditional address overflow")?;
    Ok((
        json!({"address":addr(address),"protocols_raw":format!("{bits:#x}"),
        "requirement_counts":counts,"requirements_address":addr(start),
        "requirements":all,"groups":groups}),
        next,
    ))
}

/// Decode a nominal descriptor's context and generic signature.
pub fn decode(cache: &Cache, address: u64) -> Result<Value, String> {
    Ok(
        json!({"context":crate::swift_context::nominal_context(cache,address)?,
              "generic_signature":signature(cache,address)?}),
    )
}

pub fn signature(cache: &Cache, address: u64) -> Result<Value, String> {
    read(cache, address, 4)?;
    let flags = u32_at(cache, address)?;
    let kind = flags & 0x1f;
    let fixed = match kind {
        16 => 44,
        17 | 18 => 28,
        _ => return Err("unsupported Swift nominal descriptor".into()),
    };
    if flags & 0xff00 != 0 {
        return Err("unsupported Swift nominal descriptor".into());
    }
    if flags & 0x80 == 0 {
        return Ok(Value::Null);
    }
    let header = address + fixed;
    read(cache, header, 16)?;
    let cache_rel = i32_at(cache, header)?;
    let pattern_rel = i32_at(cache, header + 4)?;
    let params = u16_at(cache, header + 8)?;
    let req_count = u16_at(cache, header + 10)?;
    let key_args = u16_at(cache, header + 12)?;
    let hflags = u16_at(cache, header + 14)?;
    let pstart = header + 16;
    let raw = read(cache, pstart, usize::from(params))?;
    let mut parameter_records = Vec::new();
    for byte in raw {
        let k = byte & 0x3f;
        parameter_records.push(json!({"raw":byte,
        "kind":match k {0=>"type",1=>"type_pack",2=>"value",_=>"unknown"},"kind_raw":k,
        "key_argument":byte&0x80!=0,"reserved_bits":byte&0x40}));
    }
    let rstart = pstart + u64::from(params);
    let rstart = (rstart + 3) & !3;
    let reqs = requirements(cache, rstart, req_count)?;
    let mut cursor = rstart + u64::from(req_count) * 12;
    let pack = if hflags & 1 != 0 {
        let p = pack_shapes(cache, cursor, &parameter_records, &reqs)?;
        cursor += 4 + u64::from(p["pack_count"].as_u64().unwrap_or(0)) * 8;
        Some(p)
    } else {
        None
    };
    let conditional = if hflags & 2 != 0 {
        let (decoded, next) = conditional_requirements(cache, cursor)?;
        cursor = next;
        Some(decoded)
    } else {
        None::<Value>
    };
    let values = if hflags & 4 != 0 {
        Some(generic_values(
            cache,
            (cursor + 3) & !3,
            &parameter_records,
        )?)
    } else {
        None
    };
    let signature = json!({"descriptor_address":addr(address),"header_address":addr(header),
        "instantiation_cache_address":if cache_rel==0 {None} else {add_rel(header,cache_rel).map(addr)},
        "pattern_address":if pattern_rel==0 {None} else {add_rel(header+4,pattern_rel).map(addr)},
        "parameter_count":params,"requirement_count":req_count,"key_argument_count":key_args,
        "header_flags":format!("{hflags:#x}"),"unknown_header_flags":format!("{:#x}",hflags&!7),
        "parameters":parameter_records,"requirements":reqs,"pack_shape":pack,
        "conditional_inverted_protocols":conditional,"generic_values":values,
        "trailing_generic_metadata_decoded":false});
    Ok(signature)
}
