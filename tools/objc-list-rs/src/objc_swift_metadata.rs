// SPDX-License-Identifier: MIT
//! Evidence for Swift class objects in the shared Objective-C pools.

use crate::cache::Cache;

type Extent = (u64, u64);

fn u32_at(bytes: &[u8], offset: usize) -> u32 {
    u32::from_le_bytes(bytes[offset..offset + 4].try_into().unwrap())
}

/// Find the 24-byte Swift ABI resilient class relocation patterns. Compact
/// function references must land in `__TEXT`; the two data
/// references must identify an Objective-C RO record and its metaclass.
pub fn resilient_extents(
    cache: &Cache,
    start: u64,
    size: u64,
    in_text: &dyn Fn(u64) -> bool,
) -> Result<Vec<Extent>, String> {
    const SIZE: usize = 24;
    let bytes = cache.read(start, size as usize)?;
    let alignment = (start.wrapping_neg() & 3) as usize;
    let mut extents = Vec::new();
    for offset in (alignment..bytes.len().saturating_sub(SIZE - 1)).step_by(4) {
        let raw = &bytes[offset..offset + SIZE];
        let address = start + offset as u64;
        let rel = |field: usize| {
            let displacement = u32_at(raw, field) as i32;
            (displacement != 0)
                .then(|| (address + field as u64).checked_add_signed(i64::from(displacement)))
                .flatten()
        };
        // These patterns use no flags or HasCustomObjCName. The destroyer
        // is mandatory even if the relocator and ivar destroyer are null.
        if !matches!(u32_at(raw, 12), 0 | 4)
            || !rel(4).is_some_and(in_text)
            || [0, 8]
                .into_iter()
                .any(|field| u32_at(raw, field) != 0 && !rel(field).is_some_and(in_text))
        {
            continue;
        }
        let (Some(ro), Some(meta)) = (rel(16), rel(20)) else {
            continue;
        };
        if ro % 8 != 0 || meta % 8 != 0 {
            continue;
        }
        let Some(meta_ro) = cache.pointer(meta + 32).ok().map(|data| data & !7) else {
            continue;
        };
        let name = |ro: u64| cache.pointer(ro + 24).ok().filter(|ptr| *ptr != 0);
        if name(ro).is_some_and(|name_ptr| name(meta_ro) == Some(name_ptr))
            && crate::objc_salvage::valid_class_ro(cache, ro, u64::MAX).is_some()
            && cache.read(meta_ro, 4).is_ok_and(|flags| flags[0] & 1 != 0)
        {
            extents.push((address, address + SIZE as u64));
        }
    }
    Ok(extents)
}

/// Generic specializations use symbol-identified RO templates. Their name
/// field remains null until Swift initializes them. Some packed templates
/// place a 40-byte metaclass immediately after the first four RO words.
fn specialization_template(cache: &Cache, address: u64, name: &str) -> Option<u64> {
    let (swift_name, meta) = if let Some(name) = name.strip_prefix("__METACLASS_DATA_") {
        (name, true)
    } else {
        (name.strip_prefix("__DATA_")?, false)
    };
    if !swift_name.starts_with("$s") || !swift_name.ends_with("GMf") {
        return None;
    }
    let raw = cache.read(address, 72).ok()?;
    let expected_flags = if meta { 0x81 } else { 0x80 };
    let expected_start = if meta { 40 } else { 16 };
    if u32_at(&raw, 0) != expected_flags
        || u32_at(&raw, 4) != expected_start
        || u32_at(&raw, 8) < expected_start
        || u32_at(&raw, 12) != 0
        || cache.pointer(address + 24).ok()? != 0
    {
        return None;
    }
    Some(72)
}

/// A residual run may bridge adjacent class and metaclass templates. Validate
/// every symbol in the run, including its size against the next symbol.
pub fn covers_specialization_templates(
    cache: &Cache,
    symbols: &[(u64, String)],
    start: u64,
    stop: u64,
    section_end: u64,
) -> bool {
    let mut cursor = start;
    for (index, (address, name)) in symbols.iter().enumerate() {
        if *address > cursor {
            return false;
        }
        let Some(size) = specialization_template(cache, *address, name) else {
            return false;
        };
        let end = address + size;
        let next = symbols
            .get(index + 1)
            .map_or(section_end, |(address, _)| *address);
        if end > next.min(section_end) {
            return false;
        }
        if stop <= end {
            return true;
        }
        cursor = end;
    }
    false
}

/// Find class object extents using Swift ABI class metadata headers. Read
/// integer fields raw: slide-info decoding applies only to pointer fields.
pub fn class_extents(cache: &Cache, start: u64, size: u64) -> Result<Vec<Extent>, String> {
    const HEADER: usize = 80;
    let bytes = cache.read(start, size as usize)?;
    let mut extents = Vec::new();
    let alignment = (start.wrapping_neg() & 7) as usize;
    for offset in (alignment..bytes.len().saturating_sub(HEADER - 1)).step_by(8) {
        let header = &bytes[offset..offset + HEADER];
        // FAST_IS_SWIFT_LEGACY / FAST_IS_SWIFT_STABLE in class_t.data.
        if header[32] & 3 == 0 {
            continue;
        }
        let word = |index| u32_at(header, index);
        let class_size = word(56) as usize;
        let address_point = word(60) as usize;
        if address_point > offset
            || address_point % 8 != 0
            || class_size % 8 != 0
            || class_size < address_point + HEADER
            || class_size > bytes.len() - (offset - address_point)
            || word(52) >> 16 != 0
        {
            continue;
        }
        let address = start + offset as u64;
        let Some(descriptor) = cache.pointer(address + 64).ok().filter(|ptr| *ptr != 0) else {
            continue;
        };
        let Ok(flags) = cache.read(descriptor, 4) else {
            continue;
        };
        // ContextDescriptorKind::Class.
        if flags[0] & 0x1f != 16 {
            continue;
        }
        let object = start + (offset - address_point) as u64;
        extents.push((object, object + class_size as u64));
    }
    extents.sort_unstable();
    Ok(extents)
}
