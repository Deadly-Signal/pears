// SPDX-License-Identifier: MIT
//! Classify unreachable Objective-C backing-pool bytes as known records/strings.
use crate::cache::Cache;

fn u32(cache: &Cache, address: u64) -> Option<u32> {
    Some(u32::from_le_bytes(
        cache.read(address, 4).ok()?.try_into().ok()?,
    ))
}
fn u64(cache: &Cache, address: u64) -> Option<u64> {
    Some(u64::from_le_bytes(
        cache.read(address, 8).ok()?.try_into().ok()?,
    ))
}
fn ptr(cache: &Cache, address: u64) -> Option<u64> {
    cache.pointer(address).ok()
}
fn readable(cache: &Cache, address: u64, size: usize) -> bool {
    cache.read(address, size).is_ok()
}
fn string_ok(cache: &Cache, address: u64, allow_empty: bool, printable: bool) -> bool {
    if address == 0 {
        return false;
    }
    let Ok(Some(bytes)) = cache.string_bytes(address) else {
        return false;
    };
    if bytes.is_empty() && !allow_empty {
        return false;
    }
    !printable
        || bytes
            .iter()
            .all(|byte| *byte >= 0x20 && *byte != 0x7f)
}
fn relative(base: u64, value: i32) -> Option<u64> {
    if value == 0 {
        return Some(0);
    }
    if value < 0 {
        base.checked_sub(u64::from(value.unsigned_abs()))
    } else {
        base.checked_add(value as u64)
    }
}

pub fn valid_method_list(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let flags = u32(cache, addr)?;
    let count = u32(cache, addr + 4)?;
    let stride = u64::from(flags & 0xfffc);
    let small = flags & 0x8000_0000 != 0;
    let direct = flags & 0x4000_0000 != 0;
    let type_buffer = flags & 0x2000_0000 != 0;
    if !small && (direct || type_buffer) {
        return None;
    }
    let minimum = if small { 12 } else { 24 };
    if stride < minimum || stride > 256 || count > 200_000 {
        return None;
    }
    let size = 8u64.checked_add(u64::from(count).checked_mul(stride)?)?;
    if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
        return None;
    }
    let start = addr + 8;
    for index in 0..u64::from(count) {
        let at = start + index * stride;
        if small {
            let n = i32::from_le_bytes(cache.read(at, 4).ok()?.try_into().ok()?);
            let t = i32::from_le_bytes(cache.read(at + 4, 4).ok()?.try_into().ok()?);
            let f = i32::from_le_bytes(cache.read(at + 8, 4).ok()?.try_into().ok()?);
            let selector = if direct {
                cache.selector_base.checked_add(u64::from(n as u32))
            } else {
                let slot = relative(at, n)?;
                if slot == 0 {
                    None
                } else {
                    ptr(cache, slot)
                }
            };
            let types = if type_buffer {
                cache.selector_base.checked_add(u64::from(t as u32))
            } else {
                relative(at + 4, t)
            };
            if !string_ok(cache, selector.filter(|s| *s != 0)?, false, true) {
                return None;
            }
            if !string_ok(cache, types.filter(|s| *s != 0)?, false, true) {
                return None;
            }
            if f != 0 && relative(at + 8, f).is_none() {
                return None;
            }
        } else {
            let selector = ptr(cache, at)?;
            let types = ptr(cache, at + 8)?;
            let imp = ptr(cache, at + 16)?;
            if !string_ok(cache, selector, false, true) || !string_ok(cache, types, false, true) {
                return None;
            }
            if imp != 0 && !readable(cache, imp, 1) {
                return None;
            }
        }
    }
    Some(size)
}

fn valid_structure_ptr(cache: &Cache, address: u64, size: usize) -> bool {
    address == 0 || readable(cache, address, size)
}

fn valid_methods_ptr(cache: &Cache, pointer: u64) -> bool {
    if pointer == 0 {
        return true;
    }
    if pointer & 1 == 0 {
        return valid_method_list(cache, pointer, u64::MAX).is_some();
    }
    let base = pointer & !1;
    let Some(stride) = u32(cache, base) else { return false };
    let Some(count) = u32(cache, base + 4) else { return false };
    if stride != 8 || count > 100_000 {
        return false;
    }
    if !readable(cache, base, 8 + count as usize * 8) {
        return false;
    }
    for index in 0..count {
        let at = base + 8 + u64::from(index) * 8;
        let raw = match u64(cache, at) {
            Some(raw) => raw,
            None => return false,
        };
        let offset = (raw >> 16) as i64;
        let offset = if offset & (1 << 47) != 0 {
            offset - (1 << 48)
        } else {
            offset
        };
        let target = if offset < 0 {
            at.checked_sub((-offset) as u64)
        } else {
            at.checked_add(offset as u64)
        };
        let Some(target) = target else { return false };
        if target == 0 || !readable(cache, target, 8) {
            return false;
        }
    }
    true
}

fn valid_property_list(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let stride = u32(cache, addr)?;
    let count = u32(cache, addr + 4)?;
    if (stride != 16 && stride != 24) || count > 100_000 {
        return None;
    }
    let size = 8u64.checked_add(u64::from(count).checked_mul(u64::from(stride))?)?;
    if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
        return None;
    }
    for index in 0..u64::from(count) {
        let at = addr + 8 + index * u64::from(stride);
        let name = ptr(cache, at)?;
        let attrs = ptr(cache, at + 8)?;
        if !string_ok(cache, name, false, true) || !string_ok(cache, attrs, true, true) {
            return None;
        }
    }
    Some(size)
}

fn valid_properties_ptr(cache: &Cache, pointer: u64) -> bool {
    if pointer == 0 {
        return true;
    }
    let mut lists = Vec::new();
    if pointer & 1 == 0 {
        lists.push(pointer);
    } else {
        let base = pointer & !1;
        let Some(stride) = u32(cache, base) else { return false };
        let Some(count) = u32(cache, base + 4) else { return false };
        if stride != 8 || count > 10_000 || !readable(cache, base, 8 + count as usize * 8) {
            return false;
        }
        for index in 0..count {
            let at = base + 8 + u64::from(index) * 8;
            let Some(raw) = u64(cache, at) else { return false };
            let offset = (raw >> 16) as i64;
            let offset = if offset & (1 << 47) != 0 {
                offset - (1 << 48)
            } else {
                offset
            };
            let Some(target) = (if offset < 0 {
                at.checked_sub((-offset) as u64)
            } else {
                at.checked_add(offset as u64)
            }) else {
                return false;
            };
            lists.push(target);
        }
    }
    lists.into_iter().all(|list| {
        valid_property_list(cache, list, u64::MAX).is_some()
    })
}

fn valid_ivar_list(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let stride = u32(cache, addr)?;
    let count = u32(cache, addr + 4)?;
    if stride < 32 || stride > 128 || count > 100_000 {
        return None;
    }
    let size = 8u64.checked_add(u64::from(count).checked_mul(u64::from(stride))?)?;
    if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
        return None;
    }
    for index in 0..u64::from(count) {
        let at = addr + 8 + index * u64::from(stride);
        let cell = ptr(cache, at)?;
        let name = ptr(cache, at + 8)?;
        let ty = ptr(cache, at + 16)?;
        if cell != 0 && !readable(cache, cell, 4) {
            return None;
        }
        if !string_ok(cache, name, false, true) {
            return None;
        }
        if !string_ok(cache, ty, true, false) {
            return None;
        }
    }
    Some(size)
}

fn valid_ivars_ptr(cache: &Cache, pointer: u64) -> bool {
    pointer == 0
        || (pointer & 1 == 0 && valid_ivar_list(cache, pointer, u64::MAX).is_some())
}

pub fn valid_protocol(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let size = u64::from(u32(cache, addr + 64)?);
    if !(72..=1024).contains(&size) || size % 8 != 0 || addr.checked_add(size)? > end {
        return None;
    }
    if !readable(cache, addr, size as usize) {
        return None;
    }
    let name = ptr(cache, addr + 8)?;
    if !string_ok(cache, name, false, true) {
        return None;
    }
    for offset in [16u64, 24, 32, 40, 48, 56] {
        let value = ptr(cache, addr + offset)?;
        if value != 0 && !readable(cache, value, 8) {
            return None;
        }
    }
    if size >= 72 {
        let extended = ptr(cache, addr + 72)?;
        if extended != 0 && !readable(cache, extended, 8) {
            return None;
        }
    }
    if size >= 80 {
        let demangled = ptr(cache, addr + 80)?;
        if demangled != 0 && !string_ok(cache, demangled, true, false) {
            return None;
        }
    }
    if size >= 96 {
        let props = ptr(cache, addr + 88)?;
        if props != 0 && !readable(cache, props, 8) {
            return None;
        }
    }
    Some(size)
}

fn valid_protocol_list(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let count = u64(cache, addr)?;
    if count > 10_000 {
        return None;
    }
    let size = 8u64.checked_add(count.checked_mul(8)?)?;
    if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
        return None;
    }
    for index in 0..count {
        let target = ptr(cache, addr + 8 + index * 8)?;
        if target == 0 || valid_protocol(cache, target, u64::MAX).is_none() {
            return None;
        }
    }
    Some(size)
}

fn valid_protocols_ptr(cache: &Cache, pointer: u64) -> bool {
    if pointer == 0 {
        return true;
    }
    let mut lists = Vec::new();
    if pointer & 1 == 0 {
        lists.push(pointer);
    } else {
        let base = pointer & !1;
        let Some(stride) = u32(cache, base) else { return false };
        let Some(count) = u32(cache, base + 4) else { return false };
        if stride != 8 || count > 10_000 || !readable(cache, base, 8 + count as usize * 8) {
            return false;
        }
        for index in 0..count {
            let at = base + 8 + u64::from(index) * 8;
            let Some(raw) = u64(cache, at) else { return false };
            let offset = (raw >> 16) as i64;
            let offset = if offset & (1 << 47) != 0 {
                offset - (1 << 48)
            } else {
                offset
            };
            let Some(target) = (if offset < 0 {
                at.checked_sub((-offset) as u64)
            } else {
                at.checked_add(offset as u64)
            }) else {
                return false;
            };
            lists.push(target);
        }
    }
    lists.into_iter().all(|list| {
        valid_protocol_list(cache, list, u64::MAX).is_some()
    })
}

/// objc4 class_ro_t appends a pointer when RO_HAS_SWIFT_INITIALIZER is set.
pub fn class_ro_size(flags: u32) -> u64 {
    72 + if flags & (1 << 6) != 0 { 8 } else { 0 }
}

pub fn valid_class_ro(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let size = class_ro_size(u32(cache, addr)?);
    if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
        return None;
    }
    let instance_start = u32(cache, addr + 4)?;
    let instance_size = u32(cache, addr + 8)?;
    if instance_start > instance_size || instance_size > 1 << 24 {
        return None;
    }
    let name = ptr(cache, addr + 24)?;
    if !string_ok(cache, name, false, true) {
        return None;
    }
    let methods = ptr(cache, addr + 32)?;
    if !valid_methods_ptr(cache, methods) {
        return None;
    }
    let protocols = ptr(cache, addr + 40)?;
    if !valid_protocols_ptr(cache, protocols) {
        return None;
    }
    let ivars = ptr(cache, addr + 48)?;
    if !valid_ivars_ptr(cache, ivars) {
        return None;
    }
    let properties = ptr(cache, addr + 64)?;
    if !valid_properties_ptr(cache, properties) {
        return None;
    }
    if size == 80 {
        let initializer = ptr(cache, addr + 72)?;
        if initializer == 0 || !readable(cache, initializer, 1) {
            return None;
        }
    }
    Some(size)
}

/// `_OBJC_EHTYPE_$_*` exception metadata: type-info pointer, name, class.
fn valid_ehtype(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    if addr.checked_add(24)? > end || !readable(cache, addr, 24) {
        return None;
    }
    let type_info = ptr(cache, addr)?;
    let name = ptr(cache, addr + 8)?;
    let class = ptr(cache, addr + 16)?;
    // objc_ehtype_vtable's address point is two words into the table;
    // the preceding word points back to the canonical id exception record.
    let id_type = ptr(cache, type_info.checked_sub(8)?)?;
    if ptr(cache, id_type)? != type_info
        || ptr(cache, id_type.checked_add(16)?)? != 0
        || cache.string_bytes(ptr(cache, id_type.checked_add(8)?)?).ok()?? != b"id"
    {
        return None;
    }
    if !string_ok(cache, name, false, true) {
        return None;
    }
    if class != 0 && !readable(cache, class, 40) {
        return None;
    }
    Some(24)
}

fn valid_class(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    if addr.checked_add(40)? > end || !readable(cache, addr, 40) {
        return None;
    }
    let isa = ptr(cache, addr)?;
    let superclass = ptr(cache, addr + 8)?;
    let cache_slot = ptr(cache, addr + 16)?;
    let data = ptr(cache, addr + 32)?;
    if isa == 0 || superclass == 0 || cache_slot == 0 || data == 0 {
        return None;
    }
    let ro = data & 0x0000_7fff_ffff_fff8;
    if ro == 0 || valid_class_ro(cache, ro, u64::MAX).is_none() {
        return None;
    }
    if !readable(cache, superclass, 40) || !readable(cache, isa, 40) {
        return None;
    }
    Some(40)
}

fn valid_relative_list(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let stride = u32(cache, addr)?;
    let count = u32(cache, addr + 4)?;
    if stride != 8 || count == 0 || count > 100_000 {
        return None;
    }
    let size = 8u64.checked_add(u64::from(count).checked_mul(8)?)?;
    if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
        return None;
    }
    for index in 0..u64::from(count) {
        let at = addr + 8 + index * 8;
        let raw = u64(cache, at)?;
        let offset = (raw >> 16) as i64;
        let offset = if offset & (1 << 47) != 0 {
            offset - (1 << 48)
        } else {
            offset
        };
        let target = if offset < 0 {
            at.checked_sub((-offset) as u64)
        } else {
            at.checked_add(offset as u64)
        }?;
        if target == 0 || !readable(cache, target, 8) {
            return None;
        }
    }
    Some(size)
}

fn valid_category(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    for size in [48u64, 56u64] {
        if addr.checked_add(size)? > end || !readable(cache, addr, size as usize) {
            continue;
        }
        let Some(name) = ptr(cache, addr) else { continue };
        if !string_ok(cache, name, false, true) {
            continue;
        }
        let mut valid = true;
        for index in 2..(size / 8) {
            let Some(value) = ptr(cache, addr + index * 8) else {
                valid = false;
                break;
            };
            if value != 0 && !readable(cache, value, 8) {
                valid = false;
                break;
            }
        }
        if valid {
            return Some(size);
        }
    }
    None
}

pub fn valid_vtable(
    cache: &Cache,
    addr: u64,
    end: u64,
    in_text: &dyn Fn(u64) -> bool,
) -> Option<u64> {
    let header = u64(cache, addr)?;
    if header == 0 || header > 0x00ff_ffff {
        return None;
    }
    let mut cursor = addr + 8;
    let mut entries = 0u64;
    while cursor + 8 <= end {
        let target = ptr(cache, cursor)?;
        if !in_text(target) {
            break;
        }
        cursor += 8;
        entries += 1;
    }
    if entries == 0 {
        return None;
    }
    Some(cursor - addr)
}

fn valid_stub(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    if addr.checked_add(16)? > end {
        return None;
    }
    let marker = u64(cache, addr)?;
    if !(1..=15).contains(&marker) {
        return None;
    }
    let pointer = ptr(cache, addr + 8)?;
    if pointer != 0 && !readable(cache, pointer, 8) {
        return None;
    }
    Some(16)
}


fn valid_string_pointer_array(cache: &Cache, addr: u64, end: u64) -> Option<u64> {
    let mut cursor = addr;
    let mut count = 0u64;
    while cursor + 8 <= end {
        let pointer = ptr(cache, cursor)?;
        if pointer == 0 {
            break;
        }
        let ok = matches!(cache.string_bytes(pointer), Ok(Some(bytes)) if !bytes.is_empty()
            && bytes.iter().all(|b| *b >= 0x20 && *b != 0x7f));
        if !ok {
            break;
        }
        cursor += 8;
        count += 1;
    }
    if count == 0 {
        None
    } else {
        Some(cursor - addr)
    }
}

/// Try to identify one record at `addr` inside an unreferenced gap.
pub fn classify(
    cache: &Cache,
    addr: u64,
    end: u64,
    section: &str,
    in_text: &dyn Fn(u64) -> bool,
) -> Option<(u64, &'static str)> {
    match section {
        "__objc_methlist" => {
            let size = valid_method_list(cache, addr, end)?;
            Some((size, "method_list"))
        }
        "__objc_const" | "__objc_data" if addr % 4 == 0 => {
            if let Some(size) = valid_ehtype(cache, addr, end) {
                return Some((size, "ehtype"));
            }
            if let Some(size) = valid_protocol(cache, addr, end) {
                return Some((size, "protocol"));
            }
            if let Some(size) = valid_class_ro(cache, addr, end) {
                return Some((size, "class_ro"));
            }
            if let Some(size) = valid_method_list(cache, addr, end) {
                return Some((size, "method_list"));
            }
            if let Some(size) = valid_property_list(cache, addr, end) {
                return Some((size, "property_list"));
            }
            if let Some(size) = valid_ivar_list(cache, addr, end) {
                return Some((size, "ivar_list"));
            }
            if let Some(size) = valid_protocol_list(cache, addr, end) {
                return Some((size, "protocol_list"));
            }
            if let Some(size) = valid_relative_list(cache, addr, end) {
                return Some((size, "relative_list"));
            }
            if section == "__objc_data" {
                if let Some(size) = valid_class(cache, addr, end) {
                    return Some((size, "class"));
                }
                if let Some(size) = valid_vtable(cache, addr, end, in_text) {
                    return Some((size, "vtable"));
                }
                if let Some(size) = valid_stub(cache, addr, end) {
                    return Some((size, "stub"));
                }
            }
            if let Some(size) = valid_string_pointer_array(cache, addr, end) {
                return Some((size, "string_pointer_array"));
            }
            let size = valid_category(cache, addr, end)?;
            Some((size, "category"))
        }
        _ => None,
    }
}

/// Validate one C string at `addr` inside a string pool and return its byte
/// length including the NUL terminator.
pub fn classify_string(cache: &Cache, addr: u64, end: u64, section: &str) -> Option<u64> {
    if addr >= end {
        return None;
    }
    let limit = (end - addr).min(1024 * 1024) as usize;
    let bytes = cache.read(addr, limit).ok()?;
    let nul = bytes.iter().position(|byte| *byte == 0)?;
    if nul == 0 {
        return None;
    }
    let text = &bytes[..nul];
    if section == "__objc_methtype" {
        let first = *text.first()?;
        let valid_start = first.is_ascii_alphanumeric()
            || matches!(first, b'^' | b'(' | b'{' | b'[' | b'@' | b'#' | b':' | b'*' | b'?' | b'<' | b'"');
        if !valid_start {
            return None;
        }
    } else if !text.iter().all(|byte| *byte >= 0x20 && *byte != 0x7f) {
        // A few unreferenced pool entries contain control bytes; they are still
        // NUL-terminated pool strings, accounted separately by the caller.
    }
    Some((nul + 1) as u64)
}
