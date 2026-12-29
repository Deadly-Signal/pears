// SPDX-License-Identifier: MIT
//! Audit collection targets and union of referenced literal backing-pool bytes.
use crate::{cache::Cache, categories, images, macho::Section};
use serde_json::{json, Value};
use std::collections::{BTreeMap, HashMap};

struct Image {
    header: u64,
    paths: Vec<String>,
    sections: Vec<Section>,
}

struct Span {
    start: u64,
    end: u64,
    image: usize,
    section: usize,
}

fn literal_stride(name: &str) -> Option<(u64, &'static str)> {
    match name {
        "__objc_intobj" => Some((24, "NSConstantIntegerNumber")),
        "__objc_floatobj" => Some((16, "NSConstantFloatNumber")),
        "__objc_doubleobj" => Some((16, "NSConstantDoubleNumber")),
        "__objc_arrayobj" => Some((24, "NSConstantArray")),
        "__objc_dictobj" => Some((40, "NSConstantDictionary")),
        "__objc_dataobj" => Some((24, "NSConstantData")),
        "__objc_dateobj" => Some((16, "NSConstantDate")),
        "__cfstring" => Some((32, "__NSCFConstantString")),
        _ => None,
    }
}

// Merge overlapping intervals: summing lengths would double-count shared vectors.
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

fn word(cache: &Cache, address: u64) -> Result<u64, String> {
    Ok(u64::from_le_bytes(
        cache.read(address, 8)?.try_into().unwrap(),
    ))
}

pub fn survey(cache: &Cache) -> Result<Value, String> {
    let mut images_all = Vec::new();
    let mut spans = Vec::new();
    for (header, paths) in images::paths(cache)? {
        let sections = cache.image_layout(header)?.sections;
        let image = images_all.len();
        for (index, section) in sections.iter().enumerate() {
            if section.size != 0 {
                spans.push(Span {
                    start: section.address,
                    end: section
                        .address
                        .checked_add(section.size)
                        .ok_or("section range overflow")?,
                    image,
                    section: index,
                });
            }
        }
        images_all.push(Image {
            header,
            paths,
            sections,
        });
    }
    spans.sort_by_key(|s| s.start);
    // Prefix maxima allow overlapping sections to be detected, not silently hidden.
    let mut max_end = Vec::with_capacity(spans.len());
    let mut end = 0;
    for span in &spans {
        end = end.max(span.end);
        max_end.push(end);
    }
    let containing = |address: u64| -> Vec<&Span> {
        let mut index = spans.partition_point(|s| s.start <= address);
        let mut found = Vec::new();
        while index > 0 && max_end[index - 1] > address {
            index -= 1;
            if spans[index].end > address {
                found.push(&spans[index]);
            }
        }
        found
    };
    let mut target_cache: HashMap<u64, (String, Option<String>)> = HashMap::new();
    let mut counts: BTreeMap<String, u64> = BTreeMap::new();
    let mut findings = Vec::new();
    let mut pools: BTreeMap<(usize, usize), Vec<(u64, u64)>> = BTreeMap::new();
    for (image_index, image) in images_all.iter().enumerate() {
        for (section_index, section) in image.sections.iter().enumerate() {
            if section.segment.starts_with("__DATA") && section.name == "__objc_arraydata"
                || (section.segment.starts_with("__DATA") || section.segment.starts_with("__TEXT"))
                    && section.name == "__objc_databytes"
            {
                pools.insert((image_index, section_index), Vec::new());
            }
        }
    }
    for (image_index, image) in images_all.iter().enumerate() {
        for section in &image.sections {
            if !section.segment.starts_with("__DATA") {
                continue;
            }
            let (stride, fields): (u64, &[(u64, u64, &str)]) = match section.name.as_str() {
                "__objc_arrayobj" => (24, &[(8, 16, "__objc_arraydata")]),
                "__objc_dictobj" => (
                    40,
                    &[(16, 24, "__objc_arraydata"), (16, 32, "__objc_arraydata")],
                ),
                "__objc_dataobj" => (24, &[(8, 16, "__objc_databytes")]),
                _ => continue,
            };
            let end = section
                .address
                .checked_add(section.size)
                .ok_or("literal section overflow")?;
            if section.size % stride != 0 {
                return Err(format!("bad literal section in {:#x}", image.header));
            }
            for address in (section.address..end).step_by(stride as usize) {
                for &(count_off, pointer_off, pool_name) in fields {
                    let count = word(cache, address + count_off)?;
                    let pointer = cache.pointer(address + pointer_off)?;
                    let bytes = if pool_name == "__objc_arraydata" {
                        count.checked_mul(8).ok_or("vector overflow")?
                    } else {
                        count
                    };
                    if bytes == 0 {
                        continue;
                    }
                    let last = pointer.checked_add(bytes).ok_or("payload overflow")?;
                    let matches: Vec<_> = image
                        .sections
                        .iter()
                        .enumerate()
                        .filter(|(idx, s)| {
                            pools.contains_key(&(image_index, *idx))
                                && s.name == pool_name
                                && pointer >= s.address
                                && s.address.checked_add(s.size).is_some_and(|end| last <= end)
                        })
                        .collect();
                    if matches.len() != 1 || (pool_name == "__objc_arraydata" && pointer % 8 != 0) {
                        findings.push(
                            json!({"image":format!("{:#x}",image.header),"paths":image.paths,
                            "record":format!("{address:#x}"),"pointer":format!("{pointer:#x}"),
                            "length":bytes,"status":"invalid_or_ambiguous_pool_range"}),
                        );
                        continue;
                    }
                    pools
                        .get_mut(&(image_index, matches[0].0))
                        .unwrap()
                        .push((pointer, last));
                    if pool_name != "__objc_arraydata" {
                        continue;
                    }
                    for offset in (0..bytes).step_by(8) {
                        let slot = pointer + offset;
                        let target = cache.pointer(slot)?;
                        let (kind, issue) = target_cache.entry(target).or_insert_with(|| {
                            if target == 0 {
                                return ("null".into(), Some("null_target".into()));
                            }
                            let matches = containing(target);
                            if matches.is_empty() {
                                return (
                                    "outside_sections".into(),
                                    Some("outside_sections".into()),
                                );
                            }
                            if matches.len() != 1 {
                                return (
                                    "ambiguous_sections".into(),
                                    Some("ambiguous_sections".into()),
                                );
                            }
                            let span = matches[0];
                            let target_section = &images_all[span.image].sections[span.section];
                            let label =
                                format!("{},{}", target_section.segment, target_section.name);
                            let expected = literal_stride(&target_section.name);
                            if let Some((size, _)) = expected {
                                if (target - span.start) % size != 0
                                    || target.checked_add(size).is_none_or(|end| end > span.end)
                                {
                                    return (label, Some("not_record_boundary".into()));
                                }
                            } else if target_section.name != "__const_cfobj2" {
                                return (label, Some("unclassified_section".into()));
                            }
                            let class = cache
                                .pointer(target)
                                .and_then(|isa| categories::objc_class_name(cache, isa))
                                .ok()
                                .flatten();
                            if let Some((_, expected_class)) = expected {
                                if class.as_deref() != Some(expected_class) {
                                    return (label, Some(format!("unexpected_class:{class:?}")));
                                }
                            } else if class.is_none() {
                                return (label, Some("unresolved_class".into()));
                            }
                            (format!("{label}:{}", class.unwrap()), None)
                        });
                        *counts.entry(kind.clone()).or_default() += 1;
                        if let Some(issue) = issue {
                            findings.push(
                                json!({"image":format!("{:#x}",image.header),"paths":image.paths,
                                "record":format!("{address:#x}"),"slot":format!("{slot:#x}"),
                                "target":format!("{target:#x}"),"status":issue}),
                            );
                        }
                    }
                }
            }
        }
    }
    let mut pool_totals: BTreeMap<String, (u64, u64, u64, u64)> = BTreeMap::new();
    let mut pool_sections = Vec::new();
    for ((image, section), intervals) in pools {
        let section = &images_all[image].sections[section];
        let merged = merge(intervals);
        let used: u64 = merged.iter().map(|(start, end)| end - start).sum();
        let mut gap_rows = Vec::new();
        let mut nonzero = 0u64;
        for (start, end) in gaps(section.address, section.address + section.size, &merged) {
            let mut address = start;
            let mut nonzero_gap = 0u64;
            while address < end {
                let size = (end - address).min(65536) as usize;
                nonzero_gap += cache
                    .read(address, size)?
                    .iter()
                    .filter(|byte| **byte != 0)
                    .count() as u64;
                address += size as u64;
            }
            nonzero += nonzero_gap;
            gap_rows.push(json!({"address":format!("{start:#x}"),"size":end-start,
                "nonzero_bytes":nonzero_gap}));
        }
        let entry = pool_totals.entry(section.name.clone()).or_default();
        entry.0 += 1;
        entry.1 += section.size;
        entry.2 += used;
        entry.3 += nonzero;
        pool_sections.push(json!({"image":format!("{:#x}",images_all[image].header),
            "paths":images_all[image].paths,
            "section":format!("{},{}",section.segment,section.name),
            "address":format!("{:#x}",section.address),"size":section.size,"referenced_bytes":used,
            "unreferenced_nonzero_bytes":nonzero,"unreferenced_ranges":gap_rows}));
    }
    let pool_totals: BTreeMap<_, _> = pool_totals.into_iter().map(|(name,(sections,bytes,used,nonzero))|
        (name,json!({"sections":sections,"bytes":bytes,"referenced_bytes":used,"unreferenced_bytes":bytes-used,
            "unreferenced_nonzero_bytes":nonzero,"unreferenced_zero_bytes":bytes-used-nonzero}))).collect();
    Ok(
        json!({"target_counts":counts,"unique_targets":target_cache.len(),"findings":findings,
        "backing_pools":pool_totals,"pool_sections":pool_sections}),
    )
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn interval_union_handles_aliases_and_gaps() {
        let merged = merge(vec![(5, 8), (0, 4), (2, 6), (5, 8), (10, 12)]);
        assert_eq!(merged, vec![(0, 8), (10, 12)]);
        assert_eq!(gaps(0, 14, &merged), vec![(8, 10), (12, 14)]);
        assert!(merge(vec![]).is_empty());
        assert_eq!(
            literal_stride("__cfstring"),
            Some((32, "__NSCFConstantString"))
        );
        assert_eq!(literal_stride("__const_cfobj2"), None);
    }
}
