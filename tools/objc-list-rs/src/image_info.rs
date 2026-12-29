// SPDX-License-Identifier: MIT
//! Detailed static objc_image_info flags, without changing unified schema 9.
use crate::{cache::Cache, images, macho::Image};
use serde_json::{json, Value};

fn fields(version: u32, flags: u32) -> Value {
    json!({
        "version":version, "flags":flags,
        "dyld_categories_optimized":flags & 1 != 0,
        "supports_gc":flags & 2 != 0,
        "requires_gc":flags & 4 != 0,
        "optimized_by_dyld":flags & 8 != 0,
        "signed_class_ro":flags & 16 != 0,
        "is_simulated":flags & 32 != 0,
        "has_category_class_properties":flags & 64 != 0,
        "optimized_by_dyld_closure":flags & 128 != 0,
        "swift_unstable_version":(flags >> 8) & 0xff,
        "swift_stable_version":flags >> 16,
    })
}

pub fn extracted(image: &Image<'_>) -> Result<Value, String> {
    let sections: Vec<_> = image
        .sections
        .iter()
        .filter(|s| s.segment.starts_with("__DATA") && s.name == "__objc_imageinfo")
        .collect();
    if sections.len() != 1 || sections[0].size < 8 {
        return Err("expected one valid __objc_imageinfo section".into());
    }
    let address = sections[0].address;
    let mut result = fields(
        image.u32(address)?,
        image.u32(address.checked_add(4).ok_or("address overflow")?)?,
    );
    result["address"] = json!(format!("{address:#x}"));
    Ok(result)
}

pub fn survey(cache: &Cache) -> Result<Value, String> {
    let mut result = Vec::new();
    for (header, paths) in images::paths(cache)? {
        let sections = cache.image_layout(header)?.sections;
        let found: Vec<_> = sections
            .iter()
            .filter(|s| s.segment.starts_with("__DATA") && s.name == "__objc_imageinfo")
            .collect();
        if found.is_empty() {
            continue;
        }
        if found.len() != 1 || found[0].size < 8 {
            return Err(format!("invalid __objc_imageinfo in {header:#x}"));
        }
        let section = found[0];
        let bytes = cache.read(section.address, 8)?;
        let mut record = fields(
            u32::from_le_bytes(bytes[..4].try_into().unwrap()),
            u32::from_le_bytes(bytes[4..].try_into().unwrap()),
        );
        record["address"] = json!(format!("{:#x}", section.address));
        record["image_address"] = json!(format!("{header:#x}"));
        record["paths"] = json!(paths);
        result.push(record);
    }
    Ok(Value::Array(result))
}

#[cfg(test)]
mod tests {
    use super::fields;
    #[test]
    fn flags_and_versions_are_independent() {
        let row = fields(9, 0x123456a5);
        assert_eq!(row["version"], 9);
        assert_eq!(row["swift_unstable_version"], 0x56);
        assert_eq!(row["swift_stable_version"], 0x1234);
        assert_eq!(row["dyld_categories_optimized"], true);
        assert_eq!(row["optimized_by_dyld"], false);
        assert_eq!(row["is_simulated"], true);
        assert_eq!(row["optimized_by_dyld_closure"], true);
    }
}
