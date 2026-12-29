// SPDX-License-Identifier: MIT
//! Static class and ivar data from rebased x86-64 images.
use crate::macho::Image;
use std::collections::HashMap;

fn at(base: u64, offset: u64) -> Result<u64, String> {
    base.checked_add(offset)
        .ok_or_else(|| "address overflow".into())
}
fn text(value: Option<Vec<u8>>) -> String {
    match value {
        None => "-".into(),
        Some(bytes) => bytes.iter().map(|b| format!("{b:02x}")).collect(),
    }
}
fn side(image: &Image<'_>, address: u64) -> Result<(String, u64), String> {
    let isa = image.u64(address)?;
    let superclass = image.u64(at(address, 8)?)?;
    let ro = image.u64(at(address, 32)?)? & !7;
    let flags = image.u32(ro)?;
    let start = image.u32(at(ro, 4)?)?;
    let size = image.u32(at(ro, 8)?)?;
    let name = text(image.string(image.u64(at(ro, 24)?)?)?);
    let methods = image.u64(at(ro, 32)?)?;
    let protocols = image.u64(at(ro, 40)?)?;
    let ivars = image.u64(at(ro, 48)?)?;
    let properties = image.u64(at(ro, 64)?)?;
    Ok((format!("{address:x}\t{isa:x}\t{superclass:x}\t{ro:x}\t{flags}\t{start}\t{size}\t{name}\t{methods:x}\t{protocols:x}\t{ivars:x}\t{properties:x}"), ivars))
}
/// Stream tab-separated records. String columns are exact bytes in hex.
pub fn write(image: &Image<'_>, out: &mut impl std::io::Write) -> Result<(), String> {
    let mut classes: Vec<(u64, Vec<String>)> = Vec::new();
    let mut indices = HashMap::new();
    let mut found = false;
    for section in &image.sections {
        if !section.segment.starts_with("__DATA")
            || !matches!(
                section.name.as_str(),
                "__objc_classlist" | "__objc_nlclslist"
            )
        {
            continue;
        }
        found = true;
        if section.size % 8 != 0 {
            return Err("invalid class list size".into());
        }
        image.read(
            section.address,
            usize::try_from(section.size).map_err(|_| "section too large")?,
        )?;
        for offset in (0..section.size).step_by(8) {
            let slot = at(section.address, offset)?;
            let pointer = image.u64(slot)?;
            if pointer == 0 {
                return Err("null class pointer".into());
            }
            let index = *indices.entry(pointer).or_insert_with(|| {
                classes.push((pointer, Vec::new()));
                classes.len() - 1
            });
            classes[index]
                .1
                .push(format!("{},{}:{slot:x}", section.segment, section.name));
        }
    }
    if !found {
        return Err("missing class list".into());
    }
    for (address, slots) in classes {
        let (class, ivars) = side(image, address)?;
        writeln!(out, "class\t{class}\t{}", slots.join(",")).map_err(|e| e.to_string())?;
        let (meta, _) = side(image, image.u64(address)?)?;
        writeln!(out, "meta\t{address:x}\t{meta}").map_err(|e| e.to_string())?;
        if ivars != 0 {
            let stride = image.u32(ivars)? as u64;
            let count = image.u32(at(ivars, 4)?)? as u64;
            if stride < 32 {
                return Err("unsupported ivar stride".into());
            }
            let start = at(ivars, 8)?;
            let len = count.checked_mul(stride).ok_or("ivar list overflow")?;
            image.read(
                start,
                usize::try_from(len).map_err(|_| "ivar list too large")?,
            )?;
            for index in 0..count {
                let entry = at(start, index * stride)?;
                let ptr = image.u64(entry)?;
                let offset = if ptr == 0 {
                    "-".into()
                } else {
                    image.u32(ptr)?.to_string()
                };
                let name = text(image.string(image.u64(at(entry, 8)?)?)?);
                let encoding = text(image.string(image.u64(at(entry, 16)?)?)?);
                writeln!(
                    out,
                    "ivar\t{address:x}\t{name}\t{encoding}\t{offset}\t{}\t{}",
                    image.u32(at(entry, 24)?)?,
                    image.u32(at(entry, 28)?)?
                )
                .map_err(|e| e.to_string())?;
            }
        }
    }
    Ok(())
}
