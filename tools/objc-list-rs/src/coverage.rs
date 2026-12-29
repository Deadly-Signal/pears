// SPDX-License-Identifier: MIT
//! Cache-wide root-slot baseline: counts are not claims of full record decoding.
use crate::{cache::Cache, images};
use serde_json::{json, Value};
use std::collections::BTreeMap;
mod census;
mod literals;
mod nested;
mod semantic;

const ROOTS: &[&str] = &[
    "__objc_classlist",
    "__objc_nlclslist",
    "__objc_catlist",
    "__objc_nlcatlist",
    "__objc_catlist2",
    "__objc_protolist",
    "__objc_stublist",
    "__objc_selrefs",
    "__objc_classrefs",
    "__objc_superrefs",
    "__objc_protorefs",
];

#[derive(Default)]
struct Counts {
    sections: u64,
    slots: u64,
    nonnull: u64,
    null: u64,
    readable: u64,
    unreadable: u64,
    outcomes: BTreeMap<String, u64>,
}

pub fn survey(cache: &Cache, deep: bool) -> Result<Value, String> {
    let mut findings = Vec::new();
    let mut audit = nested::Audit::default();
    let mut census = census::Census::default();
    let mut literals = literals::Audit::default();
    let paths = images::paths(cache)?;
    let mut counts: BTreeMap<String, Counts> = BTreeMap::new();
    let mut errors = Vec::new();
    for (header, names) in &paths {
        let layout = match cache.image_layout(*header) {
            Ok(layout) => layout,
            Err(error) => {
                errors.push(
                    json!({"image_address":format!("{header:#x}"),"paths":names,"error":error}),
                );
                continue;
            }
        };
        let info = layout
            .sections
            .iter()
            .find(|s| {
                s.segment.starts_with("__DATA") && s.name == "__objc_imageinfo" && s.size >= 8
            })
            .map(|s| s.address);
        for section in &layout.sections {
            census.observe(
                &section.segment,
                &section.name,
                section.address,
                section.size,
                *header,
                names,
            );
            if deep && census::role(&section.segment, &section.name) == "literal_records" {
                literals.check(cache, section, &layout.sections, *header);
            }
            if !section.segment.starts_with("__DATA") || !ROOTS.contains(&section.name.as_str()) {
                continue;
            }
            let count = counts.entry(section.name.clone()).or_default();
            count.sections += 1;
            if section.size % 8 != 0 || section.address.checked_add(section.size).is_none() {
                errors.push(json!({"image_address":format!("{header:#x}"),"paths":names,
                    "section":section.name,"error":"invalid root section size or range"}));
                continue;
            }
            for offset in (0..section.size).step_by(8) {
                let slot = section.address + offset;
                count.slots += 1;
                match cache.pointer(slot) {
                    Ok(0) => count.null += 1,
                    Ok(target) => {
                        count.nonnull += 1;
                        // Readability is deliberately weaker than semantic validity.
                        if cache.read(target, 1).is_ok() {
                            count.readable += 1;
                            if deep {
                                audit.root = (*header, slot, target);
                                audit.owner = target;
                                let outcome = match semantic::check(
                                    cache,
                                    &section.name,
                                    target,
                                    info,
                                    &mut audit,
                                ) {
                                    Ok((status, detail)) => {
                                        if let Some(detail) = detail {
                                            findings.push(json!({"slot":format!("{slot:#x}"),"paths":names,"section":section.name,"status":status,"detail":detail}));
                                        }
                                        status
                                    }
                                    Err(error) => {
                                        findings.push(json!({"slot":format!("{slot:#x}"),"target":format!("{target:#x}"),"paths":names,"section":section.name,"status":"failed","error":error}));
                                        "failed"
                                    }
                                };
                                *count.outcomes.entry(outcome.into()).or_default() += 1;
                            }
                        } else {
                            count.unreadable += 1;
                            errors.push(
                                json!({"image_address":format!("{header:#x}"),"paths":names,
                                "section":section.name,"slot":format!("{slot:#x}"),
                                "target":format!("{target:#x}"),"error":"unreadable target"}),
                            );
                        }
                    }
                    Err(error) => {
                        count.unreadable += 1;
                        errors.push(json!({"image_address":format!("{header:#x}"),"paths":names,
                            "section":section.name,"slot":format!("{slot:#x}"),"error":error}));
                    }
                }
            }
        }
    }
    let sections: BTreeMap<_, _> = counts.into_iter().map(|(name, count)| {let mut row=json!({
        "sections":count.sections,"slots":count.slots,"null":count.null,
        "nonnull":count.nonnull,"readable_targets":count.readable,"unreadable":count.unreadable
    }); if deep {row["semantic"]=json!(count.outcomes);} (name,row)}).collect();
    let mut result = json!({"image_count":paths.len(),"sections":sections,"errors":errors});
    result["section_census"] = census.report();
    if deep {
        result["semantic_findings"] = Value::Array(findings);
        result["nested"] = audit.report();
        result["literal_headers"] = literals.report();
    }
    Ok(result)
}
