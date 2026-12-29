// SPDX-License-Identifier: MIT
//! File-layout census; roles identify how to audit a section's contents.
use serde_json::{json, Value};
use std::collections::BTreeMap;

pub(super) fn role(segment: &str, name: &str) -> &'static str {
    if segment.starts_with("__DATA") && super::ROOTS.contains(&name) {
        return "root";
    }
    match (segment, name) {
        ("__TEXT", "__objc_init_offs") => "initializer",
        ("__TEXT", "__objc_opt_ro") => "runtime_optimization",
        (
            "__TEXT",
            "__objc_classname" | "__objc_methname" | "__objc_methtype" | "__objc_methlist"
            | "__objc_databytes",
        ) => "backing_pool",
        (s, n) if s.starts_with("__DATA") => match n {
            "__objc_arrayobj" | "__objc_dictobj" | "__objc_dataobj" | "__objc_dateobj"
            | "__objc_intobj" | "__objc_floatobj" | "__objc_doubleobj" => "literal_records",
            "__objc_const" | "__objc_data" | "__objc_ivar" | "__objc_arraydata"
            | "__objc_databytes" => "backing_pool",
            "__objc_imageinfo" => "image_info",
            "__objc_opt_ptrs" | "__objc_scoffs" | "__objc_msg_break" => "runtime_metadata",
            "__objc_dupclass" | "__objc_msgrefs" | "__objc_rawisa" | "__objc_fork_ok" => "legacy",
            _ => "unclassified",
        },
        _ => "unclassified",
    }
}

#[derive(Default)]
pub(super) struct Census {
    counts: BTreeMap<(String, String), (u64, u128)>,
    unclassified: Vec<Value>,
}

impl Census {
    pub fn observe(
        &mut self,
        segment: &str,
        name: &str,
        address: u64,
        size: u64,
        header: u64,
        paths: &[String],
    ) {
        if !name.starts_with("__objc_") {
            return;
        }
        let counts = self
            .counts
            .entry((segment.into(), name.into()))
            .or_default();
        counts.0 += 1;
        counts.1 += u128::from(size);
        if role(segment, name) == "unclassified" {
            self.unclassified.push(
                json!({"segment":segment,"name":name,"address":format!("{address:#x}"),
                "size":size,"image_address":format!("{header:#x}"),"paths":paths}),
            );
        }
    }

    pub fn report(self) -> Value {
        let families: Vec<_> = self.counts.into_iter().map(|((segment, name), (sections, bytes))| {
            json!({"segment":segment,"name":name,"role":role(&segment,&name),"sections":sections,"bytes":bytes})
        }).collect();
        json!({"families":families,"unclassified":self.unclassified})
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn census_keeps_unhandled_segments_and_names() {
        let mut census = Census::default();
        for (segment, name, size) in [
            ("__DATA_CONST", "__objc_classlist", 8),
            ("__DATA_CONST", "__objc_classlist", 16),
            ("__TEXT", "__objc_classlist", 8),
            ("__DATA", "__objc_future", 0),
            ("__TEXT", "__text", 64),
        ] {
            census.observe(segment, name, 0x2000, size, 0x1000, &["/fixture".into()]);
        }
        let report = census.report();
        assert_eq!(report["families"].as_array().unwrap().len(), 3);
        assert_eq!(report["families"][1]["bytes"], 24);
        assert_eq!(report["families"][1]["role"], "root");
        assert_eq!(report["unclassified"].as_array().unwrap().len(), 2);
        assert_eq!(report["unclassified"][1]["paths"][0], "/fixture");
    }
}
