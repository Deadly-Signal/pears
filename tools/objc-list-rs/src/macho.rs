// SPDX-License-Identifier: MIT
//! Bounded little-endian 64-bit Mach-O section discovery.

use std::collections::HashSet;

#[derive(Clone, Debug, PartialEq)]
pub struct Section {
    pub segment: String,
    pub name: String,
    pub address: u64,
    pub size: u64,
    pub flags: u32,
}

pub struct Routine {
    pub command_offset: usize,
    pub init_address: u64,
    pub init_module: u64,
}

pub struct Layout {
    pub sections: Vec<Section>,
    pub routines: Vec<Routine>,
}

fn bytes(data: &[u8], start: usize, len: usize) -> Result<&[u8], String> {
    data.get(start..start.checked_add(len).ok_or("offset overflow")?)
        .ok_or_else(|| "truncated Mach-O".into())
}
fn u32le(data: &[u8], at: usize) -> Result<u32, String> {
    Ok(u32::from_le_bytes(bytes(data, at, 4)?.try_into().unwrap()))
}
fn u64le(data: &[u8], at: usize) -> Result<u64, String> {
    Ok(u64::from_le_bytes(bytes(data, at, 8)?.try_into().unwrap()))
}

/// File-backed virtual address reader for a rebased extracted image.
pub struct Image<'a> {
    data: &'a [u8],
    segments: Vec<(u64, u64, u64)>,
    pub sections: Vec<Section>,
    pub routines: Vec<Routine>,
}
impl<'a> Image<'a> {
    pub fn new(data: &'a [u8]) -> Result<Self, String> {
        let Layout { sections, routines } = parse_layout(data, true)?;
        let mut offset = 32usize;
        let mut segments = Vec::new();
        for _ in 0..u32le(data, 16)? {
            let command = u32le(data, offset)?;
            let size = u32le(data, offset + 4)? as usize;
            if command == 0x19 {
                segments.push((
                    u64le(data, offset + 24)?,
                    u64le(data, offset + 48)?,
                    u64le(data, offset + 40)?,
                ));
            }
            offset += size;
        }
        Ok(Self {
            data,
            segments,
            sections,
            routines,
        })
    }
    pub fn read(&self, address: u64, size: usize) -> Result<&'a [u8], String> {
        for &(vm, length, file) in &self.segments {
            if let Some(within) = address.checked_sub(vm) {
                if within <= length && size as u64 <= length - within {
                    let offset = usize::try_from(file.checked_add(within).ok_or("file overflow")?)
                        .map_err(|_| "file offset too large")?;
                    return bytes(self.data, offset, size);
                }
            }
        }
        Err(format!(
            "unmapped image address {address:#x} size {size:#x}"
        ))
    }
    pub fn u32(&self, address: u64) -> Result<u32, String> {
        Ok(u32::from_le_bytes(
            self.read(address, 4)?.try_into().unwrap(),
        ))
    }

    /// A rebased image's Mach-O header is the file-backed segment at offset zero.
    pub fn header_address(&self) -> Result<u64, String> {
        self.segments
            .iter()
            .find(|&&(_, length, offset)| offset == 0 && length >= 32)
            .map(|&(address, _, _)| address)
            .ok_or_else(|| "no file-backed Mach-O header segment".into())
    }
    pub fn u64(&self, address: u64) -> Result<u64, String> {
        Ok(u64::from_le_bytes(
            self.read(address, 8)?.try_into().unwrap(),
        ))
    }
    pub fn string(&self, address: u64) -> Result<Option<Vec<u8>>, String> {
        if address == 0 {
            return Ok(None);
        }
        for &(vm, length, file) in &self.segments {
            if let Some(within) = address.checked_sub(vm) {
                if within < length {
                    let data = bytes(
                        self.data,
                        usize::try_from(file + within).map_err(|_| "offset too large")?,
                        usize::try_from(length - within).map_err(|_| "segment too large")?,
                    )?;
                    let end = data
                        .iter()
                        .position(|b| *b == 0)
                        .ok_or_else(|| format!("unterminated string at {address:#x}"))?;
                    return Ok(Some(data[..end].to_vec()));
                }
            }
        }
        Err(format!("unmapped string at {address:#x}"))
    }
}
fn name(data: &[u8], at: usize) -> Result<String, String> {
    let raw = bytes(data, at, 16)?;
    let end = raw.iter().position(|b| *b == 0).unwrap_or(16);
    if !raw[..end].is_ascii() {
        return Err("non-ASCII section name".into());
    }
    Ok(String::from_utf8(raw[..end].to_vec()).unwrap())
}

pub fn sections(data: &[u8]) -> Result<Vec<Section>, String> {
    Ok(parse_layout(data, true)?.sections)
}

/// In-cache load commands use offsets in the original image's file layout.
pub fn cache_sections(header_and_commands: &[u8]) -> Result<Vec<Section>, String> {
    Ok(cache_layout(header_and_commands)?.sections)
}

pub fn cache_layout(header_and_commands: &[u8]) -> Result<Layout, String> {
    parse_layout(header_and_commands, false)
}

fn parse_layout(data: &[u8], extracted: bool) -> Result<Layout, String> {
    if data.len() < 32 || u32le(data, 0)? != 0xfeedfacf {
        return Err(if extracted {
            "expected a little-endian 64-bit Mach-O"
        } else {
            "expected 64-bit little-endian Mach-O"
        }
        .into());
    }
    let count = u32le(data, 16)? as usize;
    let end = 32usize
        .checked_add(u32le(data, 20)? as usize)
        .ok_or("command overflow")?;
    if end > data.len() {
        return Err("truncated load commands".into());
    }
    let mut offset = 32usize;
    let mut seen = HashSet::new();
    let mut sections = Vec::new();
    let mut routines = Vec::new();
    for _ in 0..count {
        if offset.checked_add(8).ok_or("command overflow")? > end {
            return Err("truncated load command".into());
        }
        let command = u32le(data, offset)?;
        let size = u32le(data, offset + 4)? as usize;
        let next = offset.checked_add(size).ok_or("command overflow")?;
        if size < 8 || next > end {
            return Err("invalid load command size".into());
        }
        if command == 0x19 {
            if size < 72 {
                return Err("truncated segment".into());
            }
            let fileoff = u64le(data, offset + 40)?;
            let filesize = u64le(data, offset + 48)?;
            let n = u32le(data, offset + 64)? as usize;
            if n > (size - 72) / 80
                || (extracted
                    && fileoff
                        .checked_add(filesize)
                        .filter(|v| *v <= data.len() as u64)
                        .is_none())
            {
                return Err("invalid segment or sections".into());
            }
            for i in 0..n {
                let at = offset + 72 + i * 80;
                let section = Section {
                    name: name(data, at)?,
                    segment: name(data, at + 16)?,
                    address: u64le(data, at + 32)?,
                    size: u64le(data, at + 40)?,
                    flags: u32le(data, at + 64)?,
                };
                if extracted && !seen.insert((section.segment.clone(), section.name.clone())) {
                    return Err("duplicate section".into());
                }
                sections.push(section);
            }
        } else if command == 0x1a {
            // routines_command_64 includes six reserved words after init_module.
            if size != 72 {
                return Err("invalid LC_ROUTINES_64 size".into());
            }
            routines.push(Routine {
                command_offset: offset,
                init_address: u64le(data, offset + 8)?,
                init_module: u64le(data, offset + 16)?,
            });
        }
        offset = next;
    }
    Ok(Layout { sections, routines })
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn rejects_short_and_bad_commands() {
        assert!(sections(&[]).is_err());
        let mut data = vec![0u8; 40];
        data[..4].copy_from_slice(&0xfeedfacfu32.to_le_bytes());
        data[16..20].copy_from_slice(&1u32.to_le_bytes());
        data[20..24].copy_from_slice(&8u32.to_le_bytes());
        assert!(sections(&data).is_err());
    }
    #[test]
    fn decodes_section_and_rejects_truncation() {
        let mut data = vec![0u8; 184];
        data[..4].copy_from_slice(&0xfeedfacfu32.to_le_bytes());
        data[16..20].copy_from_slice(&1u32.to_le_bytes());
        data[20..24].copy_from_slice(&152u32.to_le_bytes());
        data[32..36].copy_from_slice(&0x19u32.to_le_bytes());
        data[36..40].copy_from_slice(&152u32.to_le_bytes());
        data[96..100].copy_from_slice(&1u32.to_le_bytes());
        data[104..119].copy_from_slice(b"__objc_classlis");
        data[120..126].copy_from_slice(b"__DATA");
        data[136..144].copy_from_slice(&0x1234u64.to_le_bytes());
        data[144..152].copy_from_slice(&8u64.to_le_bytes());
        let result = sections(&data).unwrap();
        assert_eq!(result[0].address, 0x1234);
        assert_eq!(result[0].size, 8);
        assert!(sections(&data[..183]).is_err());
    }
}
