// SPDX-License-Identifier: MIT
//! Cache image paths and Objective-C header-info lookup.
use crate::cache::Cache;
use serde_json::{json, Value};
use std::collections::HashMap;

/// Attach cache image records to tagged list groups in traversal order.
pub fn annotate(groups: &mut Value, images: &[Value]) -> Result<(), String> {
    for group in groups.as_array_mut().expect("decoder returns list groups") {
        if let Some(index) = group["image_index"].as_u64() {
            let image = images
                .get(index as usize)
                .ok_or_else(|| format!("header-info index out of range: {index}"))?;
            group["image"] = image.clone();
        }
    }
    Ok(())
}

pub fn paths(cache: &Cache) -> Result<Vec<(u64, Vec<String>)>, String> {
    let header = cache.read_main(0x88, 16)?;
    let offset = u64::from_le_bytes(header[..8].try_into().unwrap());
    let count = u64::from_le_bytes(header[8..].try_into().unwrap());
    let size = count
        .checked_mul(32)
        .and_then(|size| usize::try_from(size).ok())
        .ok_or("image-text table too large")?;
    let table = cache.read_main(offset, size)?;
    let length = cache.main_len()?;
    let mut page_offset = None;
    let mut page = Vec::new();
    let mut result: Vec<(u64, Vec<String>)> = Vec::new();
    let mut indices = HashMap::new();
    for row in table.chunks_exact(32) {
        let address = u64::from_le_bytes(row[16..24].try_into().unwrap());
        let mut cursor = u64::from(u32::from_le_bytes(row[28..].try_into().unwrap()));
        let mut bytes = Vec::new();
        let name = loop {
            if cursor >= length {
                return Err("unterminated image path".into());
            }
            let start = cursor & !4095;
            if page_offset != Some(start) {
                page = cache.read_main(start, (length - start).min(4096) as usize)?;
                page_offset = Some(start);
            }
            let fragment = &page[(cursor - start) as usize..];
            if let Some(end) = fragment.iter().position(|&byte| byte == 0) {
                bytes.extend_from_slice(&fragment[..end]);
                break crate::json_text::decode(&bytes);
            }
            bytes.extend_from_slice(fragment);
            cursor += fragment.len() as u64;
        };
        let index = *indices.entry(address).or_insert_with(|| {
            result.push((address, Vec::new()));
            result.len() - 1
        });
        result[index].1.push(name);
    }
    Ok(result)
}

pub fn header_images(cache: &Cache) -> Result<Value, String> {
    let base = cache
        .header_info_ro
        .ok_or("cache has no Objective-C header-info-ro table")?;
    let header = cache.read(base, 8)?;
    let count = u32::from_le_bytes(header[..4].try_into().unwrap()) as usize;
    let stride = u32::from_le_bytes(header[4..].try_into().unwrap()) as usize;
    if stride < 16 || stride % 8 != 0 {
        return Err(format!(
            "unsupported Objective-C header-info stride {stride}"
        ));
    }
    let start = base.checked_add(8).ok_or("header-info address overflow")?;
    let data = cache.read(
        start,
        count
            .checked_mul(stride)
            .ok_or("header-info table overflow")?,
    )?;
    let paths: HashMap<_, _> = paths(cache)?.into_iter().collect();
    let mut result = Vec::with_capacity(count);
    for (index, row) in data.chunks_exact(stride).enumerate() {
        let entry = start
            .checked_add((index * stride) as u64)
            .ok_or("header-info address overflow")?;
        let header = i64::from_le_bytes(row[..8].try_into().unwrap());
        let info = i64::from_le_bytes(row[8..16].try_into().unwrap());
        let (Some(header), Some(info)) = (
            entry.checked_add_signed(header),
            entry
                .checked_add(8)
                .and_then(|field| field.checked_add_signed(info)),
        ) else {
            return Err(format!("header-info offset overflows at index {index}"));
        };
        result.push(json!({"index":index,"header_address":format!("{header:#x}"),
            "image_info_address":format!("{info:#x}"),"paths":paths.get(&header).map(Vec::as_slice).unwrap_or_default()}));
    }
    Ok(Value::Array(result))
}
