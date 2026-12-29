// SPDX-License-Identifier: MIT
//! Cache-wide Objective-C backing-pool reachability audit.
//!
//! Walks every root metadata record (class, category, protocol, reference)
//! and literal record family, marking every byte of every referenced backing
//! object and string. The remaining bytes in backing pools are reported as
//! zero (padding) or nonzero (unaccounted metadata). Structural sections
//! (roots, literal records, image info, runtime metadata) are accounted for
//! by their dedicated decoders.
use crate::{cache::Cache, images, macho::Section};
use serde_json::{json, Value};
use std::collections::{BTreeMap, HashSet};

struct Image {
    header: u64,
    paths: Vec<String>,
    sections: Vec<Section>,
    has_cat_props: bool,
}

struct Pool {
    image: usize,
    section: usize,
    address: u64,
    size: u64,
    spans: Vec<(u64, u64)>,
}

fn is_backing_pool(segment: &str, name: &str) -> bool {
    match (segment, name) {
        ("__TEXT", "__objc_classname" | "__objc_methname" | "__objc_methtype"
            | "__objc_methlist" | "__objc_databytes") => true,
        (s, n) if s.starts_with("__DATA") => matches!(
            n,
            "__objc_const"
                | "__objc_data"
                | "__objc_ivar"
                | "__objc_arraydata"
                | "__objc_databytes"
        ),
        _ => false,
    }
}

fn structural_role(segment: &str, name: &str) -> Option<&'static str> {
    if !name.starts_with("__objc_") {
        return None;
    }
    if segment.starts_with("__DATA")
        && matches!(
            name,
            "__objc_classlist"
                | "__objc_nlclslist"
                | "__objc_catlist"
                | "__objc_nlcatlist"
                | "__objc_catlist2"
                | "__objc_protolist"
                | "__objc_stublist"
                | "__objc_selrefs"
                | "__objc_classrefs"
                | "__objc_superrefs"
                | "__objc_protorefs"
        )
    {
        return Some("root");
    }
    match (segment, name) {
        ("__TEXT", "__objc_init_offs") => Some("initializer"),
        ("__TEXT", "__objc_opt_ro") => Some("runtime_optimization"),
        (s, n) if s.starts_with("__DATA") => match n {
            "__objc_arrayobj" | "__objc_dictobj" | "__objc_dataobj" | "__objc_dateobj"
            | "__objc_intobj" | "__objc_floatobj" | "__objc_doubleobj" => {
                Some("literal_records")
            }
            "__objc_imageinfo" => Some("image_info"),
            "__objc_opt_ptrs" | "__objc_scoffs" | "__objc_msg_break" => Some("runtime_metadata"),
            _ => None,
        },
        _ => None,
    }
}

fn merge(mut intervals: Vec<(u64, u64)>) -> Vec<(u64, u64)> {
    intervals.sort_unstable();
    let mut result = Vec::new();
    let mut current: Option<(u64, u64)> = None;
    for (start, end) in intervals {
        current = match current {
            None => Some((start, end)),
            Some((a, b)) if start <= b => Some((a, b.max(end))),
            Some((a, b)) => {
                result.push((a, b));
                Some((start, end))
            }
        };
    }
    if let Some(range) = current {
        result.push(range);
    }
    result
}

fn gaps(start: u64, end: u64, intervals: &[(u64, u64)]) -> Vec<(u64, u64)> {
    let mut result = Vec::new();
    let mut cursor = start;
    for &(a, b) in intervals {
        if cursor < a {
            result.push((cursor, a));
        }
        cursor = b;
    }
    if cursor < end {
        result.push((cursor, end));
    }
    result
}

fn covers(ranges: &[(u64, u64)], start: u64, stop: u64) -> bool {
    let index = ranges.partition_point(|(address, _)| *address <= start);
    index > 0 && stop <= ranges[index - 1].1
}

struct Walker<'a> {
    cache: &'a Cache,
    images: &'a [Image],
    pools: Vec<Pool>,
    ranges: Vec<(u64, u64, usize)>,
    visited: HashSet<(u8, u64)>,
    errors: Vec<Value>,
    marks_outside: u64,
}

impl<'a> Walker<'a> {
    fn new(cache: &'a Cache, images: &'a [Image]) -> Result<Self, String> {
        let mut pools = Vec::new();
        let mut ranges = Vec::new();
        for (image_index, image) in images.iter().enumerate() {
            for (section_index, section) in image.sections.iter().enumerate() {
                if section.size == 0
                    || !is_backing_pool(&section.segment, &section.name)
                {
                    continue;
                }
                let end = section
                    .address
                    .checked_add(section.size)
                    .ok_or("pool section overflow")?;
                let pool = pools.len();
                pools.push(Pool {
                    image: image_index,
                    section: section_index,
                    address: section.address,
                    size: section.size,
                    spans: Vec::new(),
                });
                ranges.push((section.address, end, pool));
            }
        }
        ranges.sort_unstable();
        Ok(Self {
            cache,
            images,
            pools,
            ranges,
            visited: HashSet::new(),
            errors: Vec::new(),
            marks_outside: 0,
        })
    }

    fn error(&mut self, address: u64, message: impl Into<String>) {
        if self.errors.len() < 2000 {
            self.errors.push(json!({
                "address": format!("{address:#x}"),
                "error": message.into(),
            }));
        }
    }

    fn mark(&mut self, address: u64, size: u64) {
        if address == 0 || size == 0 {
            return;
        }
        let Some(end) = address.checked_add(size) else {
            self.error(address, "mark range overflow");
            return;
        };
        let index = self.ranges.partition_point(|r| r.0 <= address);
        let Some(&(start, limit, pool)) = index.checked_sub(1).and_then(|i| self.ranges.get(i))
        else {
            self.marks_outside += 1;
            return;
        };
        if address >= limit {
            self.marks_outside += 1;
            return;
        }
        if end > limit {
            // A record may live in a root/reference section (structural) or
            // span a non-pool region; only pool bytes are audited here.
            self.pools[pool].spans.push((address, limit));
            let section = &self.images[self.pools[pool].image].sections[self.pools[pool].section];
            self.error(
                address,
                format!(
                    "mark span {size:#x} crosses {},{} boundary at {limit:#x}",
                    section.segment, section.name
                ),
            );
            let _ = start;
            return;
        }
        self.pools[pool].spans.push((address, end));
    }

    fn read(&self, address: u64, size: usize) -> Result<Vec<u8>, String> {
        self.cache.read(address, size).map_err(|e| e.to_string())
    }

    fn pointer(&self, address: u64) -> Result<u64, String> {
        self.cache.pointer(address).map_err(|e| e.to_string())
    }

    fn u32(&self, address: u64) -> Result<u32, String> {
        Ok(u32::from_le_bytes(
            self.read(address, 4)?.try_into().unwrap(),
        ))
    }

    fn string(&mut self, address: u64, ivar: bool) -> Result<(), String> {
        if address == 0 {
            return Ok(());
        }
        let bytes = if ivar {
            self.cache.ivar_encoding(address)?
        } else {
            self.cache.string_bytes(address)?
        };
        if let Some(bytes) = bytes {
            self.mark(address, bytes.len() as u64 + 1);
        }
        Ok(())
    }

    fn layout(&mut self, address: u64, size: u32) -> Result<(), String> {
        if address == 0 {
            return Ok(());
        }
        let limit = ((u64::from(size) + 7) / 8 + 1).min(65536);
        for i in 0..limit {
            let byte = self.read(address + i, 1)?[0];
            if byte == 0 {
                self.mark(address, i + 1);
                return Ok(());
            }
        }
        self.mark(address, limit);
        Ok(())
    }

    fn signed_relative(base: u64, value: i32) -> Result<u64, String> {
        if value == 0 {
            return Ok(0);
        }
        if value < 0 {
            base.checked_sub(u64::from(value.unsigned_abs()))
                .ok_or_else(|| "relative pointer underflow".into())
        } else {
            base.checked_add(value as u64)
                .ok_or_else(|| "relative pointer overflow".into())
        }
    }

    fn targets(&mut self, pointer: u64) -> Result<Vec<u64>, String> {
        if pointer == 0 {
            return Ok(Vec::new());
        }
        if pointer & 1 == 0 {
            return Ok(vec![pointer]);
        }
        let base = pointer & !1;
        let header = self.read(base, 8)?;
        let stride = u32::from_le_bytes(header[..4].try_into().unwrap());
        let count = u32::from_le_bytes(header[4..].try_into().unwrap());
        if stride != 8 {
            return Err(format!("unsupported relative-list entry size {stride}"));
        }
        let size = u64::from(count) * 8;
        self.mark(base, 8 + size);
        let data = self.read(base + 8, size as usize)?;
        let mut result = Vec::with_capacity(count as usize);
        for (index, entry) in data.chunks_exact(8).enumerate() {
            let raw = u64::from_le_bytes(entry.try_into().unwrap());
            let offset = (raw >> 16) as i64;
            let offset = if offset & (1 << 47) != 0 {
                offset - (1 << 48)
            } else {
                offset
            };
            let at = base + 8 + index as u64 * 8;
            let target = if offset < 0 {
                at.checked_sub((-offset) as u64)
            } else {
                at.checked_add(offset as u64)
            }
            .ok_or("relative target overflow")?;
            result.push(target);
        }
        Ok(result)
    }

    fn methods(&mut self, pointer: u64) -> Result<u64, String> {
        if pointer == 0 {
            return Ok(0);
        }
        let mut total = 0u64;
        for list in self.targets(pointer)? {
            total += self.method_list(list)?;
        }
        Ok(total)
    }

    fn method_list(&mut self, address: u64) -> Result<u64, String> {
        if !self.visited.insert((4, address)) {
            return Ok(0);
        }
        let header = self.read(address, 8)?;
        let flags = u32::from_le_bytes(header[..4].try_into().unwrap());
        let count = u32::from_le_bytes(header[4..].try_into().unwrap());
        let stride = flags & 0xfffc;
        let small = flags & 0x8000_0000 != 0;
        let direct = flags & 0x4000_0000 != 0;
        let type_buffer = flags & 0x2000_0000 != 0;
        let minimum = if small { 12 } else { 24 };
        if stride < minimum && (count != 0 || stride != 0) {
            return Err(format!("invalid method entry size {stride} at {address:#x}"));
        }
        let bytes = u64::from(count) * u64::from(stride);
        self.mark(address, 8 + bytes);
        let start = address + 8;
        let data = self.read(start, bytes as usize)?;
        for (index, entry) in data.chunks_exact(stride.max(1) as usize).enumerate() {
            let at = start + index as u64 * u64::from(stride);
            if small {
                let n = i32::from_le_bytes(entry[0..4].try_into().unwrap());
                let t = i32::from_le_bytes(entry[4..8].try_into().unwrap());
                let selector = if direct {
                    self.cache.selector_base.wrapping_add(u64::from(n as u32))
                } else {
                    let refaddr = Self::signed_relative(at, n)?;
                    if refaddr == 0 {
                        0
                    } else {
                        self.pointer(refaddr)?
                    }
                };
                let typeaddr = if type_buffer {
                    self.cache.selector_base.wrapping_add(u64::from(t as u32))
                } else {
                    Self::signed_relative(at + 4, t)?
                };
                if selector != 0 {
                    self.string(selector, false)?;
                }
                if typeaddr != 0 {
                    self.string(typeaddr, false)?;
                }
            } else {
                let selector = self.pointer(at)?;
                let types = self.pointer(at + 8)?;
                if selector != 0 {
                    self.string(selector, false)?;
                }
                if types != 0 {
                    self.string(types, false)?;
                }
            }
        }
        Ok(u64::from(count))
    }

    fn properties(&mut self, pointer: u64) -> Result<(), String> {
        if pointer == 0 {
            return Ok(());
        }
        for list in self.targets(pointer)? {
            if !self.visited.insert((7, list)) {
                continue;
            }
            let header = self.read(list, 8)?;
            let stride = u32::from_le_bytes(header[..4].try_into().unwrap());
            let count = u32::from_le_bytes(header[4..].try_into().unwrap());
            if (stride < 16 && (count != 0 || stride != 0)) || stride % 8 != 0 {
                return Err(format!("invalid property entry size {stride} at {list:#x}"));
            }
            let bytes = u64::from(count) * u64::from(stride);
            self.mark(list, 8 + bytes);
            let start = list + 8;
            let _ = self.read(start, bytes as usize)?;
            for index in 0..count as usize {
                let at = start + index as u64 * u64::from(stride);
                let name = self.pointer(at)?;
                let attrs = self.pointer(at + 8)?;
                if name != 0 {
                    self.string(name, false)?;
                }
                if attrs != 0 {
                    self.string(attrs, false)?;
                }
            }
        }
        Ok(())
    }

    fn protocol_list(&mut self, address: u64) -> Result<(), String> {
        if !self.visited.insert((5, address)) {
            return Ok(());
        }
        let count = u64::from_le_bytes(self.read(address, 8)?.try_into().unwrap());
        let bytes = count.checked_mul(8).ok_or("protocol list overflow")?;
        self.mark(address, 8 + bytes);
        let _ = self.read(address + 8, bytes as usize)?;
        for index in 0..count {
            let target = self.pointer(address + 8 + index * 8)?;
            if target != 0 {
                self.protocol(target)?;
            }
        }
        Ok(())
    }

    fn protocol_lists(&mut self, pointer: u64) -> Result<(), String> {
        if pointer == 0 {
            return Ok(());
        }
        for list in self.targets(pointer)? {
            self.protocol_list(list)?;
        }
        Ok(())
    }

    fn protocol(&mut self, address: u64) -> Result<(), String> {
        if !self.visited.insert((6, address)) {
            return Ok(());
        }
        let header = self.read(address + 64, 8)?;
        let size = u32::from_le_bytes(header[..4].try_into().unwrap());
        if size < 72 {
            return Err(format!("short protocol record at {address:#x}: {size}"));
        }
        self.mark(address, u64::from(size));
        let _ = self.read(address, size as usize)?;
        let ptr = |off: u64| -> u64 { address + off };
        self.string(self.pointer(ptr(8))?, false)?;
        self.protocol_lists(self.pointer(ptr(16))?)?;
        let mut total = 0u64;
        for index in 0..4 {
            total += self.methods(self.pointer(ptr(24 + index * 8))?)?;
        }
        self.properties(self.pointer(ptr(56))?)?;
        if size >= 80 {
            let extended = self.pointer(ptr(72))?;
            if extended != 0 {
                let bytes = total.checked_mul(8).ok_or("extended types overflow")?;
                self.mark(extended, bytes);
                let _ = self.read(extended, bytes as usize)?;
                for index in 0..total {
                    let string = self.pointer(extended + index * 8)?;
                    if string != 0 {
                        self.string(string, false)?;
                    }
                }
            }
        }
        if size >= 88 {
            self.string(self.pointer(ptr(80))?, false)?;
        }
        if size >= 96 {
            self.properties(self.pointer(ptr(88))?)?;
        }
        Ok(())
    }

    fn ivars(&mut self, address: u64) -> Result<(), String> {
        if address == 0 || !self.visited.insert((9, address)) {
            return Ok(());
        }
        let header = self.read(address, 8)?;
        let stride = u32::from_le_bytes(header[..4].try_into().unwrap());
        let count = u32::from_le_bytes(header[4..].try_into().unwrap());
        if stride < 32 {
            return Err(format!("short ivar stride {stride} at {address:#x}"));
        }
        let bytes = u64::from(count) * u64::from(stride);
        self.mark(address, 8 + bytes);
        let start = address + 8;
        let _ = self.read(start, bytes as usize)?;
        for index in 0..count as u64 {
            let entry = start + index * u64::from(stride);
            let cell = self.pointer(entry)?;
            if cell != 0 {
                let size = match self.read(cell, 8) {
                    Ok(bytes) if bytes[4..].iter().all(|b| *b == 0) => 8,
                    _ => 4,
                };
                self.mark(cell, size);
            }
            let name = self.pointer(entry + 8)?;
            if name != 0 {
                self.string(name, false)?;
            }
            let ty = self.pointer(entry + 16)?;
            if ty != 0 {
                self.string(ty, true)?;
            }
        }
        Ok(())
    }

    fn class(&mut self, address: u64) -> Result<(), String> {
        if !self.visited.insert((1, address)) {
            return Ok(());
        }
        self.mark(address, 40);
        let _ = self.read(address, 40)?;
        let isa = self.pointer(address)?;
        let superclass = self.pointer(address + 8)?;
        let data = self.pointer(address + 32)?;
        if isa != 0 {
            self.class(isa)?;
        }
        if superclass != 0 {
            self.class(superclass)?;
        }
        let ro = data & 0x0000_7fff_ffff_fff8;
        if ro != 0 {
            self.class_ro(ro)?;
        }
        Ok(())
    }

    fn class_ro(&mut self, ro: u64) -> Result<(), String> {
        if !self.visited.insert((2, ro)) {
            return Ok(());
        }
        let flags = self.u32(ro)?;
        let size = crate::objc_salvage::class_ro_size(flags);
        let _ = self.read(ro, size as usize)?;
        self.mark(ro, size);
        if size == 80 {
            self.pointer(ro + 72)?;
        }
        let meta = flags & 1 != 0;
        self.string(self.pointer(ro + 24)?, false)?;
        self.methods(self.pointer(ro + 32)?)?;
        self.protocol_lists(self.pointer(ro + 40)?)?;
        if !meta {
            let size = self.u32(ro + 8)?;
            self.layout(self.pointer(ro + 16)?, size)?;
            self.ivars(self.pointer(ro + 48)?)?;
            self.layout(self.pointer(ro + 56)?, size)?;
        } else {
            let nonmeta = self.pointer(ro + 16)?;
            if nonmeta != 0 {
                self.class(nonmeta)?;
            }
            self.ivars(self.pointer(ro + 48)?)?;
            self.layout(self.pointer(ro + 56)?, 0)?;
        }
        self.properties(self.pointer(ro + 64)?)?;
        Ok(())
    }

    fn category(&mut self, address: u64, swift: bool, has_props: bool) -> Result<(), String> {
        if !self.visited.insert((11, address)) {
            return Ok(());
        }
        let size = if has_props { 56 } else { 48 };
        self.mark(address, size);
        let _ = self.read(address, size as usize)?;
        self.string(self.pointer(address)?, false)?;
        let class = self.pointer(address + 8)?;
        if swift {
            if class != 0 {
                self.mark(class, 16);
            }
        } else if class != 0 {
            self.class(class)?;
        }
        self.methods(self.pointer(address + 16)?)?;
        self.methods(self.pointer(address + 24)?)?;
        self.protocol_lists(self.pointer(address + 32)?)?;
        self.properties(self.pointer(address + 40)?)?;
        if has_props {
            self.properties(self.pointer(address + 48)?)?;
        }
        Ok(())
    }

    fn literal_sections(&mut self, image_index: usize) -> Result<(), String> {
        let image = &self.images[image_index];
        for section in &image.sections {
            if !section.segment.starts_with("__DATA") {
                continue;
            }
            let (stride, fields): (u64, &[(u64, u64, &str)]) =
                match section.name.as_str() {
                    "__objc_arrayobj" => (24, &[(8, 16, "__objc_arraydata")]),
                    "__objc_dictobj" => (
                        40,
                        &[(16, 24, "__objc_arraydata"), (16, 32, "__objc_arraydata")],
                    ),
                    "__objc_dataobj" => (24, &[(8, 16, "__objc_databytes")]),
                    _ => continue,
                };
            if section.size % stride != 0 {
                return Err(format!("bad literal section in {:#x}", image.header));
            }
            for address in (section.address..section.address + section.size).step_by(stride as usize)
            {
                let isa = self.pointer(address)?;
                if isa != 0 {
                    self.class(isa)?;
                }
                for &(count_off, pointer_off, _) in fields {
                    let count = u64::from_le_bytes(
                        self.read(address + count_off, 8)?.try_into().unwrap(),
                    );
                    let pointer = self.pointer(address + pointer_off)?;
                    let bytes = if section.name == "__objc_arrayobj"
                        || section.name == "__objc_dictobj"
                    {
                        count.checked_mul(8).ok_or("vector overflow")?
                    } else {
                        count
                    };
                    self.mark(pointer, bytes);
                }
            }
            if section.name == "__objc_intobj" || section.name == "__objc_floatobj"
                || section.name == "__objc_doubleobj" || section.name == "__objc_dateobj"
            {
                let stride = if section.name == "__objc_intobj" {
                    24
                } else {
                    16
                };
                for address in
                    (section.address..section.address + section.size).step_by(stride)
                {
                    let isa = self.pointer(address)?;
                    if isa != 0 {
                        self.class(isa)?;
                    }
                    if section.name == "__objc_intobj" {
                        let encoding = self.pointer(address + 8)?;
                        if encoding != 0 {
                            self.string(encoding, false)?;
                        }
                    }
                }
            }
        }
        Ok(())
    }

    fn roots(&mut self, image_index: usize) -> Result<(), String> {
        let image = &self.images[image_index];
        let header = image.header;
        let paths = image.paths.clone();
        let has_props = image.has_cat_props;
        let sections = image.sections.clone();
        for section in &sections {
            if !section.segment.starts_with("__DATA") || section.size % 8 != 0 {
                continue;
            }
            let name = section.name.as_str();
            let root = matches!(
                name,
                "__objc_classlist"
                    | "__objc_nlclslist"
                    | "__objc_catlist"
                    | "__objc_nlcatlist"
                    | "__objc_catlist2"
                    | "__objc_protolist"
                    | "__objc_stublist"
                    | "__objc_selrefs"
                    | "__objc_classrefs"
                    | "__objc_superrefs"
                    | "__objc_protorefs"
            );
            if !root {
                continue;
            }
            for offset in (0..section.size).step_by(8) {
                let slot = section.address + offset;
                let target = match self.pointer(slot) {
                    Ok(target) => target,
                    Err(error) => {
                        self.error(slot, error);
                        continue;
                    }
                };
                if target == 0 {
                    continue;
                }
                let result = match name {
                    "__objc_classlist" | "__objc_nlclslist" | "__objc_classrefs"
                    | "__objc_superrefs" => self.class(target),
                    "__objc_catlist" | "__objc_nlcatlist" => self.category(target, false, has_props),
                    "__objc_catlist2" => self.category(target, true, has_props),
                    "__objc_protolist" | "__objc_protorefs" => self.protocol(target),
                    "__objc_selrefs" => self.string(target, false),
                    "__objc_stublist" => {
                        self.mark(target, 16);
                        Ok(())
                    }
                    _ => Ok(()),
                };
                if let Err(error) = result {
                    self.error(
                        target,
                        format!(
                            "{} {} in {:#x} {}: {error}",
                            name,
                            format_args!("{slot:#x}"),
                            header,
                            paths.first().map(String::as_str).unwrap_or("")
                        ),
                    );
                }
            }
        }
        Ok(())
    }
}

pub fn survey(cache: &Cache) -> Result<Value, String> {
    let mut images_all = Vec::new();
    for (header, paths) in images::paths(cache)? {
        let sections = cache.image_layout(header)?.sections;
        let has_cat_props = sections
            .iter()
            .find(|s| {
                s.segment.starts_with("__DATA")
                    && s.name == "__objc_imageinfo"
                    && s.size >= 8
            })
            .map(|s| {
                cache
                    .read(s.address + 4, 4)
                    .map(|b| u32::from_le_bytes(b.try_into().unwrap()) & 0x40 != 0)
                    .unwrap_or(false)
            })
            .unwrap_or(false);
        images_all.push(Image {
            header,
            paths,
            sections,
            has_cat_props,
        });
    }
    let mut walker = Walker::new(cache, &images_all)?;
    for index in 0..images_all.len() {
        if let Err(error) = walker.roots(index) {
            walker.error(images_all[index].header, format!("roots: {error}"));
        }
        if let Err(error) = walker.literal_sections(index) {
            walker.error(images_all[index].header, format!("literals: {error}"));
        }
    }
    let mut families: BTreeMap<String, [u64; 6]> = BTreeMap::new();
    let mut salvaged: BTreeMap<String, BTreeMap<String, u64>> = BTreeMap::new();
    let mut salvaged_bytes: BTreeMap<String, u64> = BTreeMap::new();
    let mut structural: BTreeMap<&'static str, [u64; 2]> = BTreeMap::new();
    let mut findings = Vec::new();
    let mut foreign_gaps = 0u64;
    let mut foreign_samples = Vec::new();
    let mut unvalidated = 0u64;
    let mut evidence_counts = BTreeMap::new();
    let mut image_symbols = BTreeMap::new();
    let mut text_ranges = Vec::new();
    for image in &images_all {
        for section in &image.sections {
            if section.segment == "__TEXT" && section.size != 0 {
                text_ranges.push((section.address, section.address + section.size));
            }
        }
    }
    text_ranges.sort_unstable();
    let in_text = |address: u64| -> bool {
        let index = text_ranges.partition_point(|r| r.0 <= address);
        index > 0 && address < text_ranges[index - 1].1
    };
    for image in &images_all {
        for section in &image.sections {
            if let Some(role) = structural_role(&section.segment, &section.name) {
                let entry = structural.entry(role).or_default();
                entry[0] += 1;
                entry[1] += section.size;
            }
        }
    }
    for pool in &mut walker.pools {
        let section = &images_all[pool.image].sections[pool.section];
        let merged = merge(std::mem::take(&mut pool.spans));
        let used: u64 = merged.iter().map(|(a, b)| b - a).sum();
        let end = pool.address + pool.size;
        let mut nonzero = 0u64;
        let mut foreign = 0u64;
        let mut salvaged_total = 0u64;
        let mut dispatch_tails = 0u64;
        let mut dispatch_tail_bytes = 0u64;
        let counts = salvaged.entry(section.name.clone()).or_default();
        let string_pool = matches!(
            section.name.as_str(),
            "__objc_classname" | "__objc_methname" | "__objc_methtype"
        );
        let foreign_section = matches!(section.name.as_str(), "__objc_const" | "__objc_data");
        let class_extents = if foreign_section {
            merge(crate::objc_swift_metadata::class_extents(cache, pool.address, pool.size)?)
        } else {
            Vec::new()
        };
        let pattern_extents = if section.name == "__objc_data" {
            merge(crate::objc_swift_metadata::resilient_extents(
                cache, pool.address, pool.size, &in_text,
            )?)
        } else {
            Vec::new()
        };
        // Give ABI-validated Swift records priority over salvage heuristics.
        // An embedded Swift vtable can otherwise resemble an ObjC list.
        let mut boundaries: Vec<_> = class_extents.iter().chain(&pattern_extents)
            .flat_map(|&(start, end)| [start, end]).collect();
        boundaries.sort_unstable();
        boundaries.dedup();
        let gap_spans = gaps(pool.address, end, &merged).into_iter().flat_map(|(start, stop)| {
            let first = boundaries.partition_point(|point| *point <= start);
            let last = boundaries.partition_point(|point| *point < stop);
            let mut cursor = start;
            boundaries[first..last].iter().copied().chain([stop]).map(move |end| {
                let span = (cursor, end);
                cursor = end;
                span
            })
        });
        for (start, stop) in gap_spans {
            let structural_evidence = if covers(&class_extents, start, stop) {
                Some("swift_class_extent")
            } else if covers(&pattern_extents, start, stop) {
                Some("swift_resilient_class_pattern")
            } else {
                None
            };
            let mut cursor = start;
            let mut unknown_start = None;
            let mut unknown_end = start;
            let mut record_gap = |start: u64, stop: u64, nonzero_bytes: u64| -> Result<(), String> {
                let mut evidence = structural_evidence;
                let mut nearest_symbol = None;
                if evidence.is_none() && foreign_section {
                    use std::collections::btree_map::Entry;
                    let symbols = match image_symbols.entry(pool.image) {
                        Entry::Occupied(entry) => entry.into_mut(),
                        Entry::Vacant(entry) => {
                            entry.insert(cache.image_symbols(images_all[pool.image].header)?)
                        }
                    };
                    let index = symbols.partition_point(|(address, _)| *address <= start);
                    if let Some((address, name)) = index.checked_sub(1)
                        .and_then(|index| symbols.get(index))
                        .filter(|(address, _)| *address >= section.address)
                    {
                        nearest_symbol = Some(name.as_str());
                        let limit = symbols.get(index).map_or(end, |(address, _)| (*address).min(end));
                        if crate::objc_swift_metadata::covers_specialization_templates(
                            cache, &symbols[index - 1..], start, stop, end,
                        ) {
                            evidence = Some("swift_specialization_template");
                        } else if name.starts_with("__OS_dispatch_")
                            && name.ends_with("_vtable")
                            && crate::objc_salvage::valid_vtable(cache, *address, limit, &in_text)
                                .is_some_and(|size| stop <= address + size)
                        {
                            dispatch_tails += 1;
                            dispatch_tail_bytes += nonzero_bytes;
                            return Ok(());
                        }
                    }
                }
                let mut sample = json!({
                    "image": format!("{:#x}", images_all[pool.image].header),
                    "paths": images_all[pool.image].paths,
                    "section": format!("{},{}", section.segment, section.name),
                    "address": format!("{start:#x}"),
                    "size": stop - start,
                    "nonzero_bytes": nonzero_bytes,
                    "sample_hex": cache.read(start, ((stop - start).min(32)) as usize)?
                        .iter().map(|b| format!("{b:02x}")).collect::<String>(),
                });
                if let Some(kind) = evidence {
                    foreign_gaps += 1;
                    foreign += nonzero_bytes;
                    *evidence_counts.entry(kind).or_insert(0u64) += 1;
                    if foreign_samples.len() < 256 {
                        sample["evidence"] = json!(kind);
                        foreign_samples.push(sample);
                    }
                } else {
                    nonzero += nonzero_bytes;
                    sample["status"] = json!("unclassified_unreachable_bytes");
                    sample["nearest_symbol"] = json!(nearest_symbol);
                    findings.push(sample);
                    if foreign_section {
                        unvalidated += 1;
                    }
                }
                Ok(())
            };
            let mut unknown_nonzero = 0u64;
            while cursor < stop {
                let byte = cache.read(cursor, 1)?[0];
                let classified = if structural_evidence.is_some() {
                    None
                } else if string_pool {
                    if byte == 0 {
                        None
                    } else {
                        crate::objc_salvage::classify_string(cache, cursor, stop, &section.name)
                            .map(|size| (size, "string"))
                    }
                } else {
                    crate::objc_salvage::classify(
                        cache, cursor, stop, &section.name, &in_text,
                    )
                };
                if let Some((size, kind)) = classified {
                    if let Some(found) = unknown_start.take() {
                        record_gap(found, unknown_end, unknown_nonzero)?;
                        unknown_nonzero = 0;
                    }
                    *counts.entry(kind.into()).or_default() += 1;
                    salvaged_total += size;
                    cursor += size;
                } else if byte == 0 {
                    cursor += 1;
                } else {
                    if unknown_start.is_none() {
                        unknown_start = Some(cursor);
                    }
                    unknown_end = cursor + 1;
                    unknown_nonzero += 1;
                    cursor += 1;
                }
            }
            if let Some(unknown_start) = unknown_start {
                record_gap(unknown_start, unknown_end, unknown_nonzero)?;
            }
        }
        // Recount zero bytes precisely by subtracting referenced, salvaged and
        // classified nonzero bytes from the section size.
        let gap_bytes = pool.size.saturating_sub(used);
        if dispatch_tails != 0 {
            *counts.entry("dispatch_vtable_tail".into()).or_default() += dispatch_tails;
        }
        let nonzero_salvaged = salvaged_total + dispatch_tail_bytes;
        // Every byte in a gap is either a classified record/string, a zero
        // padding byte, unclassified nonzero data, or foreign Swift metadata.
        let zero = gap_bytes - nonzero_salvaged - nonzero - foreign;
        *salvaged_bytes.entry(section.name.clone()).or_default() += nonzero_salvaged;
        let entry = families.entry(section.name.clone()).or_default();
        entry[0] += 1;
        entry[1] += pool.size;
        entry[2] += used;
        entry[3] += zero;
        entry[4] += nonzero;
        entry[5] += foreign;
    }
    let mut totals = [0u64; 6];
    let families: BTreeMap<_, _> = families
        .into_iter()
        .map(|(name, counts)| {
            let salvaged_count = salvaged.get(&name);
            let salvaged_here = salvaged_bytes.get(&name).copied().unwrap_or(0);
            for (total, value) in totals.iter_mut().zip(counts) {
                *total += value;
            }
            (
                name,
                json!({
                    "sections": counts[0],
                    "bytes": counts[1],
                    "referenced_bytes": counts[2],
                    "unreferenced_zero_bytes": counts[3],
                    "unreferenced_nonzero_bytes": counts[4],
                    "foreign_swift_metadata_bytes": counts[5],
                    "salvaged_unreachable_bytes": salvaged_here,
                    "salvaged_counts": salvaged_count,
                }),
            )
        })
        .collect();
    let structural: BTreeMap<_, _> = structural
        .into_iter()
        .map(|(role, counts)| (role, json!({"sections": counts[0], "bytes": counts[1]})))
        .collect();
    Ok(json!({
        "totals": {
            "sections": totals[0],
            "bytes": totals[1],
            "referenced_bytes": totals[2],
            "unreferenced_zero_bytes": totals[3],
            "unreferenced_nonzero_bytes": totals[4],
            "salvaged_unreachable_bytes": salvaged_bytes.values().sum::<u64>(),
            "foreign_swift_metadata_bytes": totals[5],
            "foreign_swift_metadata_gaps": foreign_gaps,
            "foreign_swift_metadata_validated_gaps": foreign_gaps,
            "foreign_swift_metadata_unvalidated_gaps": unvalidated,
        },
        "families": families,
        "structural": structural,
        "findings": findings,
        "foreign_swift_samples": foreign_samples,
        "foreign_swift_evidence_counts": evidence_counts,
        "errors": walker.errors,
        "marks_outside_pools": walker.marks_outside,
    }))
}
