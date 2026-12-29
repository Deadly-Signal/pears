// SPDX-License-Identifier: MIT
//! Bounded split-cache reads and dyld slide-info v2 pointer decoding.
use std::{
    cell::RefCell,
    collections::{HashMap, VecDeque},
    fs::File,
    hash::Hash,
    os::unix::fs::FileExt,
    path::Path,
};

// FIFO limits memory without keeping the cache alive after the reader is dropped.
struct Bounded<K, V> {
    values: HashMap<K, V>,
    order: VecDeque<K>,
    limit: usize,
}
impl<K: Copy + Eq + Hash, V> Bounded<K, V> {
    fn new(limit: usize) -> Self {
        Self {
            values: HashMap::new(),
            order: VecDeque::new(),
            limit,
        }
    }
    fn insert(&mut self, key: K, value: V) {
        if self.values.contains_key(&key) {
            return;
        }
        if self.values.len() == self.limit {
            if let Some(old) = self.order.pop_front() {
                self.values.remove(&old);
            }
        }
        self.order.push_back(key);
        self.values.insert(key, value);
    }
}

pub(crate) fn path_error(path: &Path, error: std::io::Error) -> String {
    match error.raw_os_error() {
        Some(code) => {
            let text = error.to_string();
            let suffix = format!(" (os error {code})");
            let message = text.strip_suffix(&suffix).unwrap_or(&text);
            let path = path.to_string_lossy();
            let quoted = if path.contains('\'') {
                format!("{path:?}")
            } else {
                format!("'{}'", path.escape_debug())
            };
            format!("[Errno {code}] {message}: {quoted}")
        }
        None => error.to_string(),
    }
}

fn num(data: &[u8], at: usize, len: usize) -> Result<u64, String> {
    let b = data
        .get(at..at.checked_add(len).ok_or("offset overflow")?)
        .ok_or("short structure")?;
    let mut v = [0u8; 8];
    v[..len].copy_from_slice(b);
    Ok(u64::from_le_bytes(v))
}
fn file_read(file: &File, off: u64, size: usize) -> Result<Vec<u8>, String> {
    let length = file.metadata().map_err(|e| e.to_string())?.len();
    if off > length || size as u64 > length - off {
        return Err("cache file range out of bounds".into());
    }
    let mut out = vec![0; size];
    file.read_exact_at(&mut out, off)
        .map_err(|e| e.to_string())?;
    Ok(out)
}
fn table_size(count: u64, stride: u64) -> Result<usize, String> {
    usize::try_from(count.checked_mul(stride).ok_or("table overflow")?)
        .map_err(|_| "table too large".into())
}
struct Symtab {
    file: usize,
    symoff: u64,
    nsyms: usize,
    stroff: u64,
    strsize: usize,
}
struct Mapping {
    vm: u64,
    size: u64,
    off: u64,
    file: usize,
}
struct Slide {
    vm: u64,
    size: u64,
    off: u64,
    file: usize,
    info: Vec<u8>,
}
pub struct Cache {
    files: Vec<File>,
    maps: Vec<Mapping>,
    slides: Vec<Slide>,
    pages: RefCell<Bounded<(usize, u64), Vec<u8>>>,
    fixups: RefCell<Bounded<(usize, u64), HashMap<u64, u64>>>,
    pub selector_base: u64,
    pub header_info_ro: Option<u64>,
}

impl Cache {
    pub fn open(path: &Path) -> Result<Self, String> {
        let mut cache = Self {
            files: Vec::new(),
            maps: Vec::new(),
            slides: Vec::new(),
            pages: RefCell::new(Bounded::new(4096)),
            fixups: RefCell::new(Bounded::new(4096)),
            selector_base: 0,
            header_info_ro: None,
        };
        cache.open_file(path)?;
        let header = file_read(&cache.files[0], 0, 0x228)?;
        let table = file_read(
            &cache.files[0],
            num(&header, 0x188, 4)?,
            table_size(num(&header, 0x18c, 4)?, 56)?,
        )?;
        for (index, entry) in table.chunks_exact(56).enumerate() {
            let name = &entry[24..56];
            let end = name.iter().position(|b| *b == 0).unwrap_or(name.len());
            let suffix = if end == 0 {
                format!(".{:02}", index + 1)
            } else {
                std::str::from_utf8(&name[..end])
                    .map_err(|_| "invalid suffix")?
                    .to_owned()
            };
            if !suffix.starts_with('.') || suffix.contains(['/', '\\']) {
                return Err("invalid subcache suffix".into());
            }
            let mut sub = path.as_os_str().to_os_string();
            sub.push(suffix);
            let i = cache.open_file(Path::new(&sub))?;
            if file_read(&cache.files[i], 0x58, 16)? != entry[..16] {
                return Err("subcache UUID mismatch".into());
            }
        }
        cache.maps.sort_by_key(|m| m.vm);
        for pair in cache.maps.windows(2) {
            if pair[0]
                .vm
                .checked_add(pair[0].size)
                .ok_or("mapping overflow")?
                > pair[1].vm
            {
                return Err("overlapping cache mappings".into());
            }
        }
        let (base, opts_offset, opts_size) = cache.objc_optimization_location()?;
        if opts_size < 56 {
            return Err("missing Objective-C optimization header".into());
        }
        let opts = file_read(&cache.files[0], opts_offset, opts_size.min(72) as usize)?;
        if !matches!(num(&opts, 0, 4)?, 1 | 2) {
            return Err("unsupported optimization version".into());
        }
        let offset = num(&opts, 48, 8)?;
        if base == 0 || offset == 0 {
            return Err("missing selector base".into());
        }
        cache.selector_base = base.checked_add(offset).ok_or("selector overflow")?;
        let ro_offset = num(&opts, 8, 8)?;
        if ro_offset != 0 {
            cache.header_info_ro = Some(base.checked_add(ro_offset).ok_or("header-info overflow")?);
        }
        Ok(cache)
    }

    /// Shared-region base and main-file optimization header location.
    pub(crate) fn objc_optimization_location(&self) -> Result<(u64, u64, u64), String> {
        let header = self.read_main(0, 0x1e0)?;
        Ok((
            num(&header, 0xe0, 8)?,
            num(&header, 0x1d0, 8)?,
            num(&header, 0x1d8, 8)?,
        ))
    }

    /// Read a cache image's section declarations, without assuming file offsets
    /// in its load commands still describe the shared cache's physical layout.
    pub(crate) fn image_layout(&self, address: u64) -> Result<crate::macho::Layout, String> {
        let header = self.read(address, 32)?;
        if num(&header, 0, 4)? != 0xfeedfacf {
            return Err("expected 64-bit little-endian Mach-O".into());
        }
        let total = table_size(num(&header, 20, 4)? + 32, 1)?;
        crate::macho::cache_layout(&self.read(address, total)?)
    }
    pub(crate) fn read_main(&self, offset: u64, size: usize) -> Result<Vec<u8>, String> {
        file_read(&self.files[0], offset, size)
    }

    /// File index and byte offset containing a shared-cache VM address.
    fn file_for_vm(&self, address: u64) -> Result<usize, String> {
        let pos = self.maps.partition_point(|m| m.vm <= address);
        let mapping = pos
            .checked_sub(1)
            .and_then(|index| self.maps.get(index))
            .ok_or_else(|| format!("unmapped cache address {address:#x}"))?;
        let within = address - mapping.vm;
        if within >= mapping.size {
            return Err(format!("unmapped cache address {address:#x}"));
        }
        Ok(mapping.file)
    }

    /// Parse an image's LC_SYMTAB from cache load commands.
    fn image_symtab(&self, header: u64) -> Result<Option<Symtab>, String> {
        let head = self.read(header, 32)?;
        let ncmds = num(&head, 16, 4)? as usize;
        let sizeofcmds = num(&head, 20, 4)? as usize;
        let commands = self.read(header + 32, sizeofcmds)?;
        let mut offset = 0usize;
        let mut linkedit_vm = None;
        let mut symtab = None;
        for _ in 0..ncmds {
            if offset + 8 > commands.len() {
                return Err("truncated load command".into());
            }
            let cmd = num(&commands, offset, 4)? as u32;
            let size = num(&commands, offset + 4, 4)? as usize;
            if size < 8 || offset + size > commands.len() {
                return Err("invalid load command size".into());
            }
            if cmd == 0x19 && size >= 72 {
                let name = &commands[offset + 8..offset + 24];
                let end = name.iter().position(|b| *b == 0).unwrap_or(16);
                if &name[..end] == b"__LINKEDIT" {
                    linkedit_vm = Some(num(&commands, offset + 24, 8)?);
                }
            } else if cmd == 0x2 && size >= 24 {
                symtab = Some((
                    num(&commands, offset + 8, 4)?,
                    num(&commands, offset + 12, 4)? as usize,
                    num(&commands, offset + 16, 4)?,
                    num(&commands, offset + 20, 4)? as usize,
                ));
            }
            offset += size;
        }
        let (Some(vm), Some((symoff, nsyms, stroff, strsize))) = (linkedit_vm, symtab) else {
            return Ok(None);
        };
        let file = self.file_for_vm(vm)?;
        Ok(Some(Symtab {
            file,
            symoff,
            nsyms,
            stroff,
            strsize,
        }))
    }

    /// Return sorted (address, name) symbols for one cache image.
    pub(crate) fn image_symbols(&self, header: u64) -> Result<Vec<(u64, String)>, String> {
        let Some(table) = self.image_symtab(header)? else {
            return Ok(Vec::new());
        };
        let file = &self.files[table.file];
        let bytes = file_read(file, table.symoff, table_size(table.nsyms as u64, 16)?)?;
        let mut result = Vec::new();
        for entry in bytes.chunks_exact(16) {
            let strx = num(entry, 0, 4)? as u64;
            let value = num(entry, 8, 8)?;
            // n_type: accept N_SECT symbols only, excluding N_STAB entries.
            if entry[4] & 0xee != 0x0e || value == 0 || strx == 0 || strx >= table.strsize as u64 {
                continue;
            }
            let mut buffer = Vec::new();
            let mut cursor = table.stroff + strx;
            let mut remaining = (table.strsize as u64).saturating_sub(strx).min(4096);
            while remaining > 0 {
                let take = remaining.min(256) as usize;
                let chunk = file_read(file, cursor, take)?;
                if let Some(end) = chunk.iter().position(|b| *b == 0) {
                    buffer.extend_from_slice(&chunk[..end]);
                    if !buffer.is_empty() {
                        result.push((value, String::from_utf8_lossy(&buffer).into_owned()));
                    }
                    break;
                }
                buffer.extend_from_slice(&chunk);
                cursor += take as u64;
                remaining -= take as u64;
            }
        }
        result.sort_unstable();
        Ok(result)
    }

    pub(crate) fn main_len(&self) -> Result<u64, String> {
        self.files[0]
            .metadata()
            .map(|metadata| metadata.len())
            .map_err(|error| error.to_string())
    }
    fn open_file(&mut self, path: &Path) -> Result<usize, String> {
        let file = File::open(path).map_err(|error| path_error(path, error))?;
        let header = file_read(&file, 0, 0x140)?;
        if !header.starts_with(b"dyld_v1") {
            return Err(format!("not a dyld cache: {}", path.display()));
        }
        let index = self.files.len();
        let maps = file_read(
            &file,
            num(&header, 16, 4)?,
            table_size(num(&header, 20, 4)?, 32)?,
        )?;
        let len = file.metadata().map_err(|e| e.to_string())?.len();
        for row in maps.chunks_exact(32) {
            let (vm, size, off) = (num(row, 0, 8)?, num(row, 8, 8)?, num(row, 16, 8)?);
            if off > len || size > len - off || vm.checked_add(size).is_none() {
                return Err("cache mapping exceeds file".into());
            }
            self.maps.push(Mapping {
                vm,
                size,
                off,
                file: index,
            });
        }
        let slides = file_read(
            &file,
            num(&header, 0x138, 4)?,
            table_size(num(&header, 0x13c, 4)?, 56)?,
        )?;
        for row in slides.chunks_exact(56) {
            let slidesize = num(row, 32, 8)?;
            if slidesize != 0 {
                let size = usize::try_from(slidesize).map_err(|_| "slide info too large")?;
                self.slides.push(Slide {
                    vm: num(row, 0, 8)?,
                    size: num(row, 8, 8)?,
                    off: num(row, 16, 8)?,
                    file: index,
                    info: file_read(&file, num(row, 24, 8)?, size)?,
                });
            }
        }
        self.files.push(file);
        Ok(index)
    }
    pub fn read(&self, mut address: u64, mut size: usize) -> Result<Vec<u8>, String> {
        let mut result = Vec::new();
        while size > 0 {
            let pos = self.maps.partition_point(|m| m.vm <= address);
            let m = pos
                .checked_sub(1)
                .and_then(|i| self.maps.get(i))
                .ok_or_else(|| format!("unmapped cache address {address:#x}"))?;
            let within = address - m.vm;
            if within >= m.size {
                return Err(format!("unmapped cache address {address:#x}"));
            }
            let page = within / 4096;
            let page_offset = page * 4096;
            let index = (within - page_offset) as usize;
            let key = (pos - 1, page);
            if !self.pages.borrow().values.contains_key(&key) {
                let data = file_read(
                    &self.files[m.file],
                    m.off.checked_add(page_offset).ok_or("offset overflow")?,
                    (m.size - page_offset).min(4096) as usize,
                )?;
                self.pages.borrow_mut().insert(key, data);
            }
            let pages = self.pages.borrow();
            let data = &pages.values[&key];
            let amount = size.min(data.len() - index);
            result.extend_from_slice(&data[index..index + amount]);
            address = address
                .checked_add(amount as u64)
                .ok_or("address overflow")?;
            size -= amount;
        }
        Ok(result)
    }

    /// Bulk read for a table contained in one mapping, without filling page caches.
    pub(crate) fn read_contiguous(&self, address: u64, size: usize) -> Result<Vec<u8>, String> {
        if size == 0 {
            return Ok(Vec::new());
        }
        let index = self.maps.partition_point(|mapping| mapping.vm <= address);
        let mapping = index
            .checked_sub(1)
            .and_then(|index| self.maps.get(index))
            .filter(|mapping| {
                let within = address - mapping.vm;
                within < mapping.size && size as u64 <= mapping.size - within
            })
            .ok_or_else(|| format!("table span outside cache mapping at {address:#x}"))?;
        file_read(
            &self.files[mapping.file],
            mapping.off + (address - mapping.vm),
            size,
        )
    }
    /// Return raw string bytes so Python's surrogateescape data is not lost.
    pub fn string_bytes(&self, address: u64) -> Result<Option<Vec<u8>>, String> {
        self.bounded_string(address, 65536)
    }

    /// Expanded nested C structs can exceed the ordinary name limit.
    pub fn ivar_encoding(&self, address: u64) -> Result<Option<Vec<u8>>, String> {
        self.bounded_string(address, 1024 * 1024)
    }

    fn bounded_string(&self, mut address: u64, limit: usize) -> Result<Option<Vec<u8>>, String> {
        if address == 0 {
            return Ok(None);
        }
        let mut out = Vec::new();
        while out.len() < limit {
            let pos = self.maps.partition_point(|m| m.vm <= address);
            let m = pos
                .checked_sub(1)
                .and_then(|i| self.maps.get(i))
                .ok_or_else(|| format!("unmapped cache address {address:#x}"))?;
            let within = address - m.vm;
            if within >= m.size {
                return Err(format!("unmapped cache address {address:#x}"));
            }
            let count = ((m.size - within).min(256) as usize).min(limit - out.len());
            let chunk = self.read(address, count)?;
            if let Some(end) = chunk.iter().position(|b| *b == 0) {
                out.extend_from_slice(&chunk[..end]);
                return Ok(Some(out));
            }
            out.extend_from_slice(&chunk);
            address = address
                .checked_add(count as u64)
                .ok_or("address overflow")?;
        }
        Err(format!("cache string exceeds {limit} bytes"))
    }
    pub fn pointer(&self, address: u64) -> Result<u64, String> {
        let raw = num(&self.read(address, 8)?, 0, 8)?;
        for (slide_index, slide) in self.slides.iter().enumerate() {
            if address >= slide.vm
                && address - slide.vm <= slide.size.saturating_sub(8)
                && slide.size >= 8
            {
                let page_size = num(&slide.info, 4, 4)?;
                if page_size == 0 {
                    return Err("invalid slide page size".into());
                }
                let page = (address - slide.vm) / page_size;
                let pageoff = page.checked_mul(page_size).ok_or("page overflow")?;
                let key = (slide_index, page);
                if !self.fixups.borrow().values.contains_key(&key) {
                    let data = file_read(
                        &self.files[slide.file],
                        slide.off.checked_add(pageoff).ok_or("offset overflow")?,
                        usize::try_from(
                            page_size.min(
                                slide
                                    .size
                                    .checked_sub(pageoff)
                                    .ok_or("page out of bounds")?,
                            ),
                        )
                        .map_err(|_| "page too large")?,
                    )?;
                    let decoded = decode_fixups(&slide.info, &data, page)?;
                    self.fixups.borrow_mut().insert(key, decoded);
                }
                return Ok(*self.fixups.borrow().values[&key]
                    .get(&(address - slide.vm - pageoff))
                    .unwrap_or(&raw));
            }
        }
        Ok(raw)
    }
}

fn decode_fixups(info: &[u8], data: &[u8], page: u64) -> Result<HashMap<u64, u64>, String> {
    let version = num(info, 0, 4)?;
    let ps = num(info, 4, 4)?;
    let start_off = num(info, 8, 4)?;
    let start_count = num(info, 12, 4)?;
    let extra_off = num(info, 16, 4)?;
    let extra_count = num(info, 20, 4)?;
    let mask = num(info, 24, 8)?;
    let add = num(info, 32, 8)?;
    if version != 2 || ps == 0 || mask == 0 || mask.trailing_zeros() < 2 {
        return Err("unsupported slide info".into());
    }
    if start_off + start_count * 2 > info.len() as u64
        || extra_off + extra_count * 2 > info.len() as u64
        || page >= start_count
    {
        return Err("invalid slide tables".into());
    }
    let start = num(info, (start_off + page * 2) as usize, 2)?;
    if start == 0x4000 {
        return Ok(HashMap::new());
    }
    let mut starts = Vec::new();
    if start & 0x8000 != 0 {
        let mut index = start & 0x3fff;
        loop {
            if index >= extra_count {
                return Err("slide extras out of bounds".into());
            }
            let e = num(info, (extra_off + index * 2) as usize, 2)?;
            starts.push((e & 0x7fff) * 4);
            index += 1;
            if e & 0x8000 != 0 {
                break;
            }
        }
    } else {
        starts.push(start * 4);
    }
    let mut result = HashMap::new();
    for mut off in starts {
        loop {
            let word = num(data, usize::try_from(off).map_err(|_| "chain overflow")?, 8)?;
            let value = word & !mask;
            result.insert(
                off,
                if value == 0 {
                    0
                } else {
                    value.checked_add(add).ok_or("pointer overflow")?
                },
            );
            let delta = (word & mask) >> (mask.trailing_zeros() - 2);
            if delta == 0 {
                break;
            }
            off = off.checked_add(delta).ok_or("chain overflow")?;
        }
    }
    Ok(result)
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn slide_v2_and_malformed() {
        let mut info = vec![0u8; 42];
        for (at, n) in [(0, 2u32), (4, 4096), (8, 40), (12, 1)] {
            info[at..at + 4].copy_from_slice(&n.to_le_bytes());
        }
        info[24..32].copy_from_slice(&0xc000000000000000u64.to_le_bytes());
        info[32..40].copy_from_slice(&0x1000u64.to_le_bytes());
        let page = 7u64.to_le_bytes();
        assert_eq!(
            decode_fixups(&info, &page, 0).unwrap().get(&0),
            Some(&0x1007)
        );
        assert!(!decode_fixups(&info, &page, 0).unwrap().contains_key(&4));
        info[0] = 3;
        assert!(decode_fixups(&info, &page, 0).is_err());
    }
    #[test]
    fn cache_eviction_and_string_bounds() {
        let mut bounded = Bounded::new(2);
        bounded.insert(1, 10);
        bounded.insert(2, 20);
        bounded.insert(3, 30);
        assert!(!bounded.values.contains_key(&1));
        assert_eq!(bounded.values.len(), 2);

        let path = std::env::temp_dir().join(format!("objc-cache-test-{}", std::process::id()));
        let mut data = vec![b'x'; 4098];
        data[4094..4098].copy_from_slice(&[b'a', 0xff, b'b', 0]);
        std::fs::write(&path, &data).unwrap();
        let file = File::open(&path).unwrap();
        std::fs::remove_file(path).unwrap();
        let cache = Cache {
            files: vec![file],
            maps: vec![Mapping {
                vm: 0x1000,
                size: 4098,
                off: 0,
                file: 0,
            }],
            slides: vec![],
            pages: RefCell::new(Bounded::new(2)),
            fixups: RefCell::new(Bounded::new(2)),
            selector_base: 0,
            header_info_ro: None,
        };
        assert_eq!(cache.string_bytes(0).unwrap(), None);
        assert_eq!(
            cache.string_bytes(0x1ffe).unwrap(),
            Some(vec![b'a', 0xff, b'b'])
        );
        assert_eq!(cache.pages.borrow().values.len(), 2);
        assert!(cache.string_bytes(0x2002).is_err());
        assert!(cache.read(0x2001, 2).is_err());
    }
    #[test]
    fn real_tahoe_pointers_if_available() {
        let Ok(path) = std::env::var("OBJC_TEST_CACHE") else {
            return;
        };
        let cache = Cache::open(Path::new(&path)).unwrap();
        // 25G229 MTLIGAccelDevice.hwInfo, independently measured to NUL.
        let hw_info = 0x7ffb0d035db1;
        assert!(cache.string_bytes(hw_info).is_err());
        let encoding = cache.ivar_encoding(hw_info).unwrap().unwrap();
        assert_eq!(encoding.len(), 65671);
        assert!(encoding.starts_with(b"{IntelHwInfoRec="));
        assert_eq!(encoding.last(), Some(&b'}'));
        for (address, expected) in [
            (0x7ff842295860, 0x7ff8437c4968),
            (0x7ff843cc3f10, 0x7ff843cc4890),
            (0x7ff843cc4898, 0x7ff80d942e91),
        ] {
            assert_eq!(cache.pointer(address).unwrap(), expected);
        }
        assert_eq!(
            cache.string_bytes(0x7ff822c373a4).unwrap().unwrap(),
            b"setPunchoutShadow:"
        );
        let n = cache.fixups.borrow().values.len();
        assert_eq!(cache.pointer(0x7ff843cc4898).unwrap(), 0x7ff80d942e91);
        assert_eq!(cache.fixups.borrow().values.len(), n);
        assert!(cache.read(u64::MAX, 8).is_err());
    }
}
