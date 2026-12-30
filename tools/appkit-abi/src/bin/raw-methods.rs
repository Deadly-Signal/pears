// SPDX-License-Identifier: MIT
//! Read local class layouts and method encodings from an x86-64 Mach-O
//! using DYLD_CHAINED_PTR_64 rebases. Supports 24-byte absolute and 12-byte
//! relative Objective-C method entries. Relative selector fields resolve
//! through `__objc_selrefs` when their target lands in that section, and as
//! direct strings otherwise. This is not a general dyld loader.
use serde_json::{json, Value};
use std::{collections::BTreeMap, env, fs, io, process::ExitCode};

struct Image {
    data: Vec<u8>,
    segments: Vec<(u64, u64, u64)>, // vmaddr, fileoff, filesize
    sections: BTreeMap<String, (u64, u64)>,
    chained_import_names: Vec<String>,
}

fn superclass_name_from_symbol(symbol: &str) -> Option<&str> {
    let (_, class_name) = symbol.rsplit_once("$_")?;
    (!class_name.is_empty()).then_some(class_name)
}

impl Image {
    fn u32(&self, at: usize) -> Result<u32, String> {
        Ok(u32::from_le_bytes(
            self.data
                .get(at..at.checked_add(4).ok_or("overflow")?)
                .ok_or("truncated u32")?
                .try_into()
                .unwrap(),
        ))
    }
    fn i32(&self, at: usize) -> Result<i32, String> {
        Ok(i32::from_le_bytes(
            self.data
                .get(at..at.checked_add(4).ok_or("overflow")?)
                .ok_or("truncated i32")?
                .try_into()
                .unwrap(),
        ))
    }
    fn u64(&self, at: usize) -> Result<u64, String> {
        Ok(u64::from_le_bytes(
            self.data
                .get(at..at.checked_add(8).ok_or("overflow")?)
                .ok_or("truncated u64")?
                .try_into()
                .unwrap(),
        ))
    }
    fn offset(&self, addr: u64, size: u64) -> Result<usize, String> {
        for &(vm, file, len) in &self.segments {
            if let Some(delta) = addr.checked_sub(vm) {
                if delta.checked_add(size).is_some_and(|end| end <= len) {
                    return usize::try_from(file.checked_add(delta).ok_or("offset overflow")?)
                        .map_err(|_| "offset overflow".into());
                }
            }
        }
        Err(format!("address {addr:#x} outside file-backed segments"))
    }
    fn word(&self, addr: u64) -> Result<u64, String> {
        self.u64(self.offset(addr, 8)?)
    }
    fn bound_symbol(&self, addr: u64) -> Result<Option<&str>, String> {
        let raw = self.word(addr)?;
        if raw >> 63 == 0 {
            return Ok(None);
        }
        if self.chained_import_names.is_empty() {
            return Ok(None);
        }
        let ordinal = (raw & 0x00ff_ffff) as usize;
        self.chained_import_names
            .get(ordinal)
            .map(|name| Some(name.as_str()))
            .ok_or_else(|| format!("invalid chained import ordinal {ordinal} at {addr:#x}"))
    }
    fn pointer(&self, addr: u64) -> Result<Option<u64>, String> {
        let raw = self.word(addr)?;
        if raw == 0 {
            return Ok(Some(0));
        }
        if raw >> 63 != 0 {
            return Ok(None);
        } // bound import, not a local rebase
        let target = raw & 0x0000_000f_ffff_ffff;
        let high = (raw >> 36) & 0xff;
        Ok(Some(target | (high << 56)))
    }
    fn local(&self, addr: u64) -> Result<u64, String> {
        self.pointer(addr)?
            .ok_or_else(|| format!("bound pointer at {addr:#x}"))
    }
    fn relative_target(&self, field: u64) -> Result<u64, String> {
        let offset = self.i32(self.offset(field, 4)?)?;
        let target = field
            .checked_add_signed(i64::from(offset))
            .ok_or("relative pointer overflow")?;
        self.offset(target, 1)?;
        Ok(target)
    }
    fn in_section(&self, name: &str, addr: u64, size: u64) -> bool {
        self.sections.get(name).is_some_and(|&(base, len)| {
            addr.checked_sub(base)
                .and_then(|delta| delta.checked_add(size))
                .is_some_and(|end| end <= len)
        })
    }
    fn method_selector(&self, field: u64, relative: bool) -> Result<String, String> {
        let address = if relative {
            let target = self.relative_target(field)?;
            if self.in_section("__objc_selrefs", target, 8) {
                self.local(target)?
            } else {
                target
            }
        } else {
            self.local(field)?
        };
        self.string(address)
    }
    fn method_types(&self, field: u64, relative: bool) -> Result<String, String> {
        let address = if relative {
            self.relative_target(field)?
        } else {
            self.local(field)?
        };
        self.string(address)
    }
    fn string(&self, addr: u64) -> Result<String, String> {
        let offset = self.offset(addr, 1)?;
        let available = &self.data[offset..];
        let end = available
            .iter()
            .position(|&b| b == 0)
            .ok_or("unterminated string")?;
        std::str::from_utf8(&available[..end])
            .map(str::to_owned)
            .map_err(|e| e.to_string())
    }
    fn from_bytes(data: Vec<u8>) -> Result<Self, String> {
        let mut image = Self {
            data,
            segments: Vec::new(),
            sections: BTreeMap::new(),
            chained_import_names: Vec::new(),
        };
        if image.u32(0)? != 0xfeedfacf || image.u32(4)? != 0x01000007 {
            return Err("expected thin little-endian x86-64 Mach-O".into());
        }
        let ncmds = image.u32(16)?;
        let commands_end = 32usize
            .checked_add(image.u32(20)? as usize)
            .ok_or("commands overflow")?;
        if commands_end > image.data.len() || ncmds > 65536 {
            return Err("invalid load command region".into());
        }
        let mut at = 32;
        let mut fixups = None;
        for _ in 0..ncmds {
            let cmd = image.u32(at)?;
            let size = image.u32(at + 4)? as usize;
            if size < 8 || at.checked_add(size).is_none_or(|end| end > commands_end) {
                return Err("invalid load command".into());
            }
            if cmd == 0x19 {
                if size < 72 {
                    return Err("short segment".into());
                }
                let vm = image.u64(at + 24)?;
                let file = image.u64(at + 40)?;
                let len = image.u64(at + 48)?;
                if file
                    .checked_add(len)
                    .is_none_or(|end| end > image.data.len() as u64)
                {
                    return Err("segment exceeds file".into());
                }
                let nsects = image.u32(at + 64)? as usize;
                if 72usize
                    .checked_add(nsects.checked_mul(80).ok_or("sections overflow")?)
                    .is_none_or(|n| n > size)
                {
                    return Err("short sections".into());
                }
                image.segments.push((vm, file, len));
                for i in 0..nsects {
                    let s = at + 72 + 80 * i;
                    let bytes = &image.data[s..s + 16];
                    let name = std::str::from_utf8(bytes.split(|&b| b == 0).next().unwrap())
                        .map_err(|e| e.to_string())?;
                    if name == "__objc_classlist"
                        || name == "__objc_catlist"
                        || name == "__objc_selrefs"
                    {
                        if image
                            .sections
                            .insert(name.to_owned(), (image.u64(s + 32)?, image.u64(s + 40)?))
                            .is_some()
                        {
                            return Err(format!("duplicate {name}"));
                        }
                    }
                }
            } else if cmd == 0x80000034 {
                if size < 16 {
                    return Err("short chained fixups command".into());
                }
                fixups = Some(image.u32(at + 8)? as usize);
            }
            at += size;
        }
        let start = fixups.ok_or("missing chained fixups")?;
        let imports_offset = image.u32(start + 8)? as usize;
        let symbols_offset = image.u32(start + 12)? as usize;
        let imports_count = image.u32(start + 16)? as usize;
        let imports_format = image.u32(start + 20)?;
        let symbols_format = image.u32(start + 24)?;
        let import_entry_size = match imports_format {
            1 => 4usize,
            2 => 8usize,
            3 => 16usize,
            _ => {
                return Err(format!(
                    "unsupported chained import format {imports_format}"
                ))
            }
        };
        if symbols_format == 0 {
            for index in 0..imports_count {
                let entry = start
                    .checked_add(imports_offset)
                    .and_then(|base| base.checked_add(index.checked_mul(import_entry_size)?))
                    .ok_or("chained import offset overflow")?;
                let name_offset = match imports_format {
                    1 => (image.u32(entry)? >> 9) as usize,
                    2 | 3 => (image.u64(entry)? >> 32) as usize,
                    _ => unreachable!(),
                };
                let name_start = start
                    .checked_add(symbols_offset)
                    .and_then(|base| base.checked_add(name_offset))
                    .ok_or("chained import name offset overflow")?;
                let available = image
                    .data
                    .get(name_start..)
                    .ok_or("chained import name outside file")?;
                let end = available
                    .iter()
                    .position(|byte| *byte == 0)
                    .ok_or("unterminated chained import name")?;
                let name =
                    std::str::from_utf8(&available[..end]).map_err(|error| error.to_string())?;
                image.chained_import_names.push(name.to_owned());
            }
        }
        let starts = start
            .checked_add(image.u32(start + 4)? as usize)
            .ok_or("starts overflow")?;
        let count = image.u32(starts)? as usize;
        if count > image.segments.len() {
            return Err("invalid fixup segment count".into());
        }
        for i in 0..count {
            let relative = image.u32(starts + 4 + i * 4)? as usize;
            if relative != 0 {
                let format = image.u32(starts + relative + 4)? >> 16;
                if format != 2 {
                    return Err(format!("unsupported chained pointer format {format}"));
                }
            }
        }
        if image.segments.first().map(|s| s.0) != Some(0) {
            return Err("nonzero image base unsupported".into());
        }
        Ok(image)
    }
    fn class_name(&self, class: u64) -> Result<String, String> {
        let ro = self.local(class + 32)? & !7;
        self.string(self.local(ro + 24)?)
    }
    fn class_layout(&self, class: u64, name: &str) -> Result<Value, String> {
        let superclass = match self.pointer(class + 8)? {
            Some(address) if address != 0 => self.class_name(address).ok(),
            None => self
                .bound_symbol(class + 8)?
                .and_then(superclass_name_from_symbol)
                .map(str::to_owned),
            _ => None,
        };
        let ro = self.local(class + 32)? & !7;
        let instance_start = self.u32(self.offset(ro + 4, 4)?)?;
        let instance_size = self.u32(self.offset(ro + 8, 4)?)?;
        let list = self.local(ro + 48)?;
        let mut ivars = Vec::new();
        if list != 0 {
            let off = self.offset(list, 8)?;
            let flags = self.u32(off)?;
            let count = self.u32(off + 4)?;
            let entry_size = u64::from(flags & 0xffff);
            if entry_size < 32 || count > 100_000 {
                return Err(format!(
                    "unsupported ivar list for {name} at {list:#x} flags={flags:#x} count={count}"
                ));
            }
            self.offset(
                list + 8,
                entry_size
                    .checked_mul(u64::from(count))
                    .ok_or("ivar list overflow")?,
            )?;
            for index in 0..u64::from(count) {
                let entry = list
                    .checked_add(8)
                    .and_then(|base| base.checked_add(index.checked_mul(entry_size)?))
                    .ok_or("ivar entry overflow")?;
                let offset_pointer = self.local(entry)?;
                let offset = self.u32(self.offset(offset_pointer, 4)?)?;
                let ivar_name = self.string(self.local(entry + 8)?)?;
                let ivar_type = self.string(self.local(entry + 16)?)?;
                let alignment_log2 = self.u32(self.offset(entry + 24, 4)?)?;
                let size = self.u32(self.offset(entry + 28, 4)?)?;
                ivars.push(json!({
                    "name": ivar_name,
                    "type": ivar_type,
                    "offset": offset,
                    "alignment_log2": alignment_log2,
                    "size": size,
                }));
            }
        }
        Ok(
            json!({"name":name,"superclass":superclass,"instance_start":instance_start,"instance_size":instance_size,"ivars":ivars}),
        )
    }

    fn methods(
        &self,
        list: u64,
        class: &str,
        side: char,
        source: &str,
        out: &mut Vec<Value>,
    ) -> Result<(), String> {
        if list == 0 {
            return Ok(());
        }
        let off = self.offset(list, 8)?;
        let flags = self.u32(off)?;
        let count = self.u32(off + 4)? as u64;
        // Objective-C reserves the low two size bits for list state flags.
        let size = u64::from(flags & 0xfffc);
        let relative = flags & 0x8000_0000 != 0;
        if (relative && size < 12) || (!relative && size < 24) || count > 100_000 {
            return Err(format!(
                "unsupported method list at {list:#x} flags={flags:#x} count={count}"
            ));
        }
        self.offset(list, 8 + size.checked_mul(count).ok_or("list overflow")?)?;
        for i in 0..count {
            let entry = list
                .checked_add(8)
                .and_then(|base| {
                    i.checked_mul(size)
                        .and_then(|delta| base.checked_add(delta))
                })
                .ok_or("method entry overflow")?;
            let selector = self.method_selector(entry, relative)?;
            let types = self.method_types(entry + if relative { 4 } else { 8 }, relative)?;
            out.push(json!({"class":class,"side":side.to_string(),"selector":selector,"types":types,"source":source}));
        }
        Ok(())
    }
    fn inventory(&self) -> Result<Value, String> {
        let mut out = Vec::new();
        let mut classes = BTreeMap::new();
        let mut unresolved_categories = 0;
        for section in ["__objc_classlist", "__objc_catlist"] {
            let Some(&(base, size)) = self.sections.get(section) else {
                // Images with no categories legitimately omit this section.
                if section == "__objc_catlist" {
                    continue;
                }
                return Err(format!("missing {section}"));
            };
            if size % 8 != 0 {
                return Err(format!("misaligned {section}"));
            }
            for slot in (0..size).step_by(8) {
                let addr = self.local(base + slot)?;
                if addr == 0 {
                    continue;
                }
                if section == "__objc_classlist" {
                    let class = self.class_name(addr)?;
                    let ro = self.local(addr + 32)? & !7;
                    let layout = self.class_layout(addr, &class)?;
                    if classes.insert(class.clone(), layout).is_some() {
                        return Err(format!("duplicate class: {class}"));
                    }
                    self.methods(self.local(ro + 32)?, &class, '-', "class", &mut out)?;
                    let meta = self.local(addr)?;
                    let meta_ro = self.local(meta + 32)? & !7;
                    self.methods(self.local(meta_ro + 32)?, &class, '+', "class", &mut out)?;
                } else {
                    let Some(owner) = self.pointer(addr + 8)? else {
                        unresolved_categories += 1;
                        continue;
                    };
                    if owner == 0 {
                        unresolved_categories += 1;
                        continue;
                    }
                    let class = self.class_name(owner)?;
                    let category = self.string(self.local(addr)?)?;
                    self.methods(self.local(addr + 16)?, &class, '-', &category, &mut out)?;
                    self.methods(self.local(addr + 24)?, &class, '+', &category, &mut out)?;
                }
            }
        }
        Ok(
            json!({"classes":classes,"methods":out,"unresolved_external_categories":unresolved_categories}),
        )
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn write_u32(data: &mut [u8], at: usize, value: u32) {
        data[at..at + 4].copy_from_slice(&value.to_le_bytes());
    }
    fn write_i32(data: &mut [u8], at: usize, value: i32) {
        data[at..at + 4].copy_from_slice(&value.to_le_bytes());
    }

    #[test]
    fn extracts_rebased_method_and_rejects_bound_or_small_lists() {
        let mut data = vec![0u8; 256];
        data[32..36].copy_from_slice(&24u32.to_le_bytes());
        data[36..40].copy_from_slice(&1u32.to_le_bytes());
        data[40..48].copy_from_slice(&(128u64 | (3u64 << 51)).to_le_bytes());
        data[48..56].copy_from_slice(&(144u64 | (2u64 << 51)).to_le_bytes());
        data[128..132].copy_from_slice(b"run\0");
        data[144..152].copy_from_slice(b"v16@0:8\0");
        let mut image = Image {
            data,
            segments: vec![(0, 0, 256)],
            sections: BTreeMap::new(),
            chained_import_names: Vec::new(),
        };
        let mut methods = Vec::new();
        image
            .methods(32, "NSApplication", '-', "OpenRun", &mut methods)
            .unwrap();
        assert_eq!(methods[0]["types"], "v16@0:8");
        assert_eq!(methods[0]["source"], "OpenRun");
        image.data[40..48].copy_from_slice(&(1u64 << 63).to_le_bytes());
        assert!(image
            .methods(32, "NSApplication", '-', "OpenRun", &mut Vec::new())
            .is_err());
        image.data[32..36].copy_from_slice(&0x8000_0008u32.to_le_bytes());
        assert!(image
            .methods(32, "NSApplication", '-', "OpenRun", &mut Vec::new())
            .is_err());
    }

    #[test]
    fn extracts_relative_method_with_selref_and_signed_type_offset() {
        let mut data = vec![0u8; 256];
        // Low-bit list state flags are not part of the 12-byte entry size.
        write_u32(&mut data, 64, 0xc000_000f);
        write_u32(&mut data, 68, 1);
        // Small method fields are signed offsets relative to each field.
        write_i32(&mut data, 72, 160 - 72);
        write_i32(&mut data, 76, 32 - 76);
        write_i32(&mut data, 80, 200 - 80);
        data[32..40].copy_from_slice(b"v16@0:8\0");
        data[160..168].copy_from_slice(&216u64.to_le_bytes());
        data[216..220].copy_from_slice(b"run\0");

        let mut image = Image {
            data,
            segments: vec![(0, 0, 256)],
            sections: BTreeMap::from([("__objc_selrefs".into(), (160, 8))]),
            chained_import_names: Vec::new(),
        };
        let mut methods = Vec::new();
        image
            .methods(64, "NSApplication", '-', "OpenRun", &mut methods)
            .unwrap();
        assert_eq!(methods[0]["selector"], "run");
        assert_eq!(methods[0]["types"], "v16@0:8");
        assert_eq!(methods[0]["source"], "OpenRun");

        // Relative selector offsets outside __objc_selrefs name the string
        // directly, as in a shared-cache direct-selector method list.
        write_i32(&mut image.data, 72, 216 - 72);
        let mut methods = Vec::new();
        image
            .methods(64, "NSApplication", '-', "direct", &mut methods)
            .unwrap();
        assert_eq!(methods[0]["selector"], "run");
        assert_eq!(methods[0]["types"], "v16@0:8");
    }

    #[test]
    fn rejects_non_macho_input() {
        assert!(Image::from_bytes(vec![0; 64]).is_err());
    }

    #[test]
    fn normalizes_external_objective_c_class_symbols() {
        assert_eq!(
            superclass_name_from_symbol("_OBJC_CLASS_$_NSObject"),
            Some("NSObject")
        );
        assert_eq!(superclass_name_from_symbol("_some_function"), None);
    }

    #[test]
    fn permits_absent_category_section_but_requires_classlist() {
        let mut image = Image {
            data: vec![],
            segments: vec![],
            sections: BTreeMap::new(),
            chained_import_names: Vec::new(),
        };
        assert!(image.inventory().is_err());
        image.sections.insert("__objc_classlist".into(), (0, 0));
        let inventory = image.inventory().unwrap();
        assert_eq!(inventory["methods"].as_array().unwrap().len(), 0);
        assert_eq!(inventory["unresolved_external_categories"], 0);
    }

    #[test]
    fn reads_instance_size_and_ivar_offsets_from_class_ro() {
        let mut data = vec![0u8; 384];
        // class_t.ro -> class_ro_t; class_ro_t has instanceSize at +8 and
        // ivarLayout at +48 for the 64-bit Objective-C ABI.
        data[96..104].copy_from_slice(&160u64.to_le_bytes());
        write_u32(&mut data, 164, 8);
        write_u32(&mut data, 168, 16);
        data[208..216].copy_from_slice(&216u64.to_le_bytes());
        write_u32(&mut data, 216, 32);
        write_u32(&mut data, 220, 1);
        data[224..232].copy_from_slice(&256u64.to_le_bytes());
        data[232..240].copy_from_slice(&280u64.to_le_bytes());
        data[240..248].copy_from_slice(&288u64.to_le_bytes());
        write_u32(&mut data, 248, 2);
        write_u32(&mut data, 252, 4);
        write_u32(&mut data, 256, 12);
        data[280..287].copy_from_slice(b"_value\0");
        data[288..290].copy_from_slice(b"i\0");

        let image = Image {
            data,
            segments: vec![(0, 0, 384)],
            sections: BTreeMap::new(),
            chained_import_names: Vec::new(),
        };
        let layout = image.class_layout(64, "Example").unwrap();
        assert_eq!(layout["instance_start"], 8);
        assert_eq!(layout["instance_size"], 16);
        assert_eq!(layout["ivars"][0]["name"], "_value");
        assert_eq!(layout["ivars"][0]["type"], "i");
        assert_eq!(layout["ivars"][0]["offset"], 12);
        assert_eq!(layout["ivars"][0]["alignment_log2"], 2);
        assert_eq!(layout["ivars"][0]["size"], 4);
    }
}
fn run() -> Result<(), String> {
    let args: Vec<_> = env::args().skip(1).collect();
    let [path] = args.as_slice() else {
        return Err("usage: raw-methods <x86_64-chained-macho>".into());
    };
    let image = Image::from_bytes(fs::read(path).map_err(|e| format!("{path}: {e}"))?)?;
    serde_json::to_writer(io::stdout().lock(), &image.inventory()?).map_err(|e| e.to_string())
}
fn main() -> ExitCode {
    match run() {
        Ok(()) => ExitCode::SUCCESS,
        Err(e) => {
            eprintln!("raw-methods: {e}");
            ExitCode::FAILURE
        }
    }
}
