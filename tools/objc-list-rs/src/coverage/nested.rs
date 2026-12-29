// SPDX-License-Identifier: MIT
//! Count occurrences, including lists reached from multiple root slots.
use crate::type_encoding;
use serde_json::{json, Value};
use std::collections::{BTreeMap, HashMap};

#[derive(Default)]
pub(super) struct Audit {
    pub root: (u64, u64, u64),
    pub owner: u64,
    tokens: Vec<Value>,
    counts: BTreeMap<&'static str, BTreeMap<String, u64>>,
    samples: BTreeMap<String, HashMap<String, u64>>,
    parsed: [HashMap<String, (String, String)>; 2],
    causes: BTreeMap<String, BTreeMap<String, u64>>,
}

fn rows(v: &Value) -> impl Iterator<Item = &Value> {
    v.as_array().into_iter().flatten()
}

impl Audit {
    fn token(&mut self, kind: &str, parsed: &Value, source: Value) {
        let (header, slot, target) = self.root;
        self.tokens.push(
            json!({"image":format!("{header:#x}"),"slot":format!("{slot:#x}"),
            "target":format!("{target:#x}"),"owner":format!("{:#x}",self.owner),
            "kind":kind,"source":source,"raw":parsed["raw"],"issues":parsed["issues"]}),
        );
    }
    // Choose one diagnostic per occurrence so totals reconcile with counts.
    fn diagnostic(parsed: &Value) -> String {
        parsed["issues"][0]["code"]
            .as_str()
            .unwrap_or("unspecified")
            .to_owned()
    }
    fn cause(&mut self, kind: &str, status: &str, code: String) {
        *self
            .causes
            .entry(format!("{kind}:{status}"))
            .or_default()
            .entry(code)
            .or_default() += 1;
    }
    pub fn record(&mut self, kind: &'static str, status: &str, raw: Option<&str>) {
        *self
            .counts
            .entry(kind)
            .or_default()
            .entry(status.into())
            .or_default() += 1;
        if !matches!(status, "ok" | "absent") {
            let key = format!("{kind}:{status}");
            let sample = raw.unwrap_or("<null>").chars().take(160).collect();
            *self
                .samples
                .entry(key)
                .or_default()
                .entry(sample)
                .or_default() += 1;
        }
    }
    pub fn encoding(
        &mut self,
        kind: &'static str,
        raw: Option<&str>,
        method: bool,
        source: impl FnOnce() -> Value,
    ) {
        let Some(text) = raw else {
            return self.record(kind, "missing", None);
        };
        if text.is_empty() {
            return self.record(kind, "empty", raw);
        }
        let memo = &mut self.parsed[method as usize];
        let (status, code) = if let Some(hit) = memo.get(text) {
            hit.clone()
        } else {
            let parsed = if method {
                type_encoding::method(raw)
            } else {
                type_encoding::single(text)
            };
            let status = parsed["status"].as_str().unwrap().to_owned();
            let outcome = (
                status.clone(),
                if status == "ok" {
                    String::new()
                } else {
                    Self::diagnostic(&parsed)
                },
            );
            memo.insert(text.into(), outcome.clone());
            outcome
        };
        if !code.is_empty() {
            if code == "unknown_token" {
                let parsed = if method {
                    type_encoding::method(raw)
                } else {
                    type_encoding::single(text)
                };
                self.token(kind, &parsed, source());
            }
            self.cause(kind, &status, code);
        }
        self.record(kind, &status, raw);
    }
    pub fn methods(&mut self, v: &Value) {
        for list in rows(&v["lists"]) {
            for (index, m) in rows(&list["methods"]).enumerate() {
                self.encoding(
                    "method",
                    m["types"].as_str(),
                    true,
                    || json!({"list":list["address"],"index":index,"selector":m["selector"]}),
                );
            }
        }
    }
    pub fn properties(&mut self, v: &Value) {
        for list in rows(v) {
            for (index, p) in rows(&list["properties"]).enumerate() {
                let d = &p["decoded_attributes"];
                if let Some(status) = d["decoded_type"]["status"].as_str().filter(|s| *s != "ok") {
                    let code = Self::diagnostic(&d["decoded_type"]);
                    if code == "unknown_token" {
                        self.token(
                            "property",
                            &d["decoded_type"],
                            json!({"list":list["address"],"index":index,"name":p["name"]}),
                        );
                    }
                    self.cause("property", status, code);
                }
                self.record(
                    "property",
                    d["decoded_type"]["status"].as_str().unwrap_or("missing"),
                    d["type_encoding"].as_str(),
                );
            }
        }
    }
    pub fn record_lists(&mut self, row: &Value) {
        for key in ["instance_properties", "class_properties"] {
            self.properties(&row[key]);
        }
        for key in ["instance_methods", "class_methods"] {
            self.methods(&row[key]);
        }
        if let Some(groups) = row["methods"].as_object() {
            for group in groups.values() {
                self.methods(group);
            }
        }
        for (index, ty) in rows(&row["decoded_extended_method_types"]).enumerate() {
            if let Some(status) = ty["status"]
                .as_str()
                .filter(|s| *s != "ok" && *s != "missing")
            {
                let code = Self::diagnostic(ty);
                if code == "unknown_token" {
                    self.token("extended_method",ty,json!({"list":row["extended_method_types_address"],"index":index,"protocol":row["name"]}));
                }
                self.cause("extended_method", status, code);
            }
            self.record(
                "extended_method",
                ty["status"].as_str().unwrap_or("missing"),
                ty["raw"].as_str(),
            );
        }
    }
    pub fn report(self) -> Value {
        let mut examples = BTreeMap::new();
        for (key, values) in self.samples {
            let mut sorted: Vec<_> = values.into_iter().collect();
            sorted.sort_by_key(|(s, n)| (std::cmp::Reverse(*n), s.clone()));
            sorted.truncate(10);
            examples.insert(key, sorted);
        }
        json!({"counts":self.counts,"top_prefixes":examples,"first_issues":self.causes,"unknown_tokens":self.tokens})
    }
}
