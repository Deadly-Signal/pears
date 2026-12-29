// SPDX-License-Identifier: MIT
//! Streaming schema 9 JSONL with the Python inventory's ordering and diagnostics.
mod category_stage;

use crate::{
    cache::Cache, categories, collection_literals, data_literals, images, json_inventory,
    macho::Image, methods, number_literals, objc_references, properties, protocols,
    symbols::ClassSymbols,
};
use serde_json::{json, Value};
use std::{
    collections::{HashMap, HashSet, VecDeque},
    io::Write,
};

struct Emitter<'a, W> {
    cache: &'a Cache,
    images: &'a [Value],
    filter: Option<&'a str>,
    queue: VecDeque<u64>,
    count: Value,
    out: W,
}

impl<W: Write> Emitter<'_, W> {
    fn emit(&mut self, kind: &str, mut fields: Value) -> Result<(), String> {
        fields["kind"] = Value::String(kind.to_owned());
        crate::json_text::write(&mut self.out, &fields).map_err(|error| error.to_string())?;
        self.out.write_all(b"\n").map_err(|error| error.to_string())
    }

    fn increment(&mut self, key: &str) {
        self.count[key] = json!(self.count[key].as_u64().expect("summary counter") + 1);
    }

    fn error(&mut self, label: &str, error: String) -> Value {
        self.increment("errors");
        json!({"error":error,"context":label})
    }

    fn attempt(&mut self, label: &str, result: Result<Value, String>) -> Value {
        result.unwrap_or_else(|error| self.error(label, error))
    }

    fn annotate_record(&mut self, label: &str, groups: &mut Value) -> Result<(), String> {
        if let Err(error) = annotate(groups, self.images) {
            let problem = self.error(label, error);
            self.emit("error", problem)?;
        }
        Ok(())
    }

    fn class_side(&mut self, side: &Value, label: &str) -> Value {
        let methods = methods::decode(self.cache, address(&side["methods_address"]), true)
            .and_then(|mut result| {
                annotate(&mut result["lists"], self.images)?;
                Ok(result)
            });
        let adopted = protocols::references(self.cache, address(&side["protocols_address"]))
            .and_then(|mut result| {
                annotate(&mut result, self.images)?;
                self.queue.extend(list_refs(&result));
                Ok(result)
            });
        let properties = properties::decode(self.cache, address(&side["properties_address"]))
            .and_then(|mut result| {
                annotate(&mut result, self.images)?;
                Ok(result)
            });
        let mut result = json!({});
        result["methods"] = self.attempt(&format!("{label}.methods"), methods);
        result["protocols"] = self.attempt(&format!("{label}.protocols"), adopted);
        result["properties"] = self.attempt(&format!("{label}.properties"), properties);
        result
    }

    fn classes(&mut self, classes: Vec<Value>) -> Result<(), String> {
        let mut superclass_cache = HashMap::new();
        for mut class in classes {
            let superclass = address(&class["superclass_address"]);
            if superclass == 0 {
                class["superclass_resolution"] = json!("root");
            } else if nonempty(&class["superclass"]).is_some() {
                class["superclass_resolution"] = json!("image_class_list");
            } else {
                let resolved = superclass_cache.entry(superclass).or_insert_with(|| {
                    let result =
                        categories::objc_class_name(self.cache, superclass).and_then(|name| {
                            name.filter(|name| !name.is_empty())
                                .ok_or_else(|| "class name is null".into())
                        });
                    if result.is_err() {
                        self.increment("errors");
                    }
                    result
                });
                match resolved {
                    Ok(name) => {
                        class["superclass"] = json!(name);
                        class["superclass_resolution"] = json!("cache_class_metadata");
                    }
                    Err(error) => {
                        class["superclass_resolution"] = json!("unresolved");
                        class["superclass_error"] = json!(error);
                    }
                }
            }
            let label = nonempty(&class["name"])
                .or_else(|| class["address"].as_str())
                .unwrap_or("");
            let mut details = json!({});
            details["instance"] = self.class_side(&class, label);
            details["class"] = self.class_side(&class["metaclass"], &format!("{label}.metaclass"));
            self.emit("class", metadata(class, Some(details)))?;
            self.increment("classes");
        }
        Ok(())
    }

    fn protocol_graph(&mut self) -> Result<(), String> {
        let mut seen = HashSet::new();
        while let Some(address) = self.queue.pop_front() {
            if !seen.insert(address) {
                continue;
            }
            let mut record = match protocols::record(self.cache, address) {
                Ok(record) => record,
                Err(error) => {
                    let problem = self.error(&format!("protocol.{address:#x}"), error);
                    self.emit("error", problem)?;
                    continue;
                }
            };
            for label in ["adopted", "instance_properties", "class_properties"] {
                self.annotate_record(
                    &format!("protocol.{address:#x}.{label}"),
                    &mut record[label],
                )?;
            }
            // JSON object ordering is independent of Python's error emission order.
            for label in [
                "required_instance",
                "required_class",
                "optional_instance",
                "optional_class",
            ] {
                self.annotate_record(
                    &format!("protocol.{address:#x}.{label}"),
                    &mut record["methods"][label]["lists"],
                )?;
            }
            self.queue.extend(list_refs(&record["adopted"]));
            self.emit("protocol", metadata(record, None))?;
            self.increment("protocols");
        }
        Ok(())
    }

    fn record(&mut self, kind: &str, row: Value) -> Result<(), String> {
        if row.get("error").is_some() {
            self.increment("errors");
        }
        self.emit(kind, metadata(row, None))
    }
}

fn metadata(value: Value, details: Option<Value>) -> Value {
    let mut row = json!({});
    row["metadata"] = value;
    if let Some(details) = details {
        row["details"] = details;
    }
    row
}

fn nonempty(value: &Value) -> Option<&str> {
    value.as_str().filter(|text| !text.is_empty())
}

fn annotate(groups: &mut Value, images: &[Value]) -> Result<(), String> {
    for group in groups.as_array_mut().expect("decoder returns list groups") {
        if let Some(index) = group["image_index"].as_u64() {
            let image = images
                .get(index as usize)
                .ok_or_else(|| format!("header-info index out of range: {index}"))?;
            group["image"] = image.clone();
        }
    }
    Ok(())
}

fn address(value: &Value) -> u64 {
    value
        .as_str()
        .and_then(|text| u64::from_str_radix(text.trim_start_matches("0x"), 16).ok())
        .unwrap_or(0)
}

fn list_refs(groups: &Value) -> Vec<u64> {
    groups
        .as_array()
        .into_iter()
        .flatten()
        .flat_map(|group| group["protocols"].as_array().into_iter().flatten())
        .map(|item| address(&item["address"]))
        .collect()
}

fn protocol_roots(image: &Image<'_>, queue: &mut VecDeque<u64>) -> Result<(), String> {
    for section in image.sections.iter().filter(|section| {
        section.segment.starts_with("__DATA") && section.name == "__objc_protolist"
    }) {
        if section.size % 8 != 0 {
            return Err(format!("invalid {},{} size", section.segment, section.name));
        }
        for offset in (0..section.size).step_by(8) {
            let slot = section
                .address
                .checked_add(offset)
                .ok_or("section overflow")?;
            let target = image.u64(slot)?;
            if target == 0 {
                return Err(format!("null {} pointer at {slot:#x}", section.name));
            }
            queue.push_back(target);
        }
    }
    Ok(())
}

pub fn emit_inventory(
    image: &Image<'_>,
    cache: &Cache,
    out: &mut impl Write,
    filter: Option<&str>,
    symbols: Option<&ClassSymbols>,
) -> Result<u64, String> {
    let Value::Array(images) = images::header_images(cache)? else {
        unreachable!()
    };
    let mut classes = if image.sections.iter().any(|section| {
        section.segment.starts_with("__DATA")
            && matches!(
                section.name.as_str(),
                "__objc_classlist" | "__objc_nlclslist"
            )
    }) {
        let mut inventory = json_inventory::inventory(image)?;
        let Value::Array(classes) = inventory["classes"].take() else {
            unreachable!()
        };
        classes
    } else {
        Vec::new()
    };
    if let Some(filter) = filter {
        classes.retain(|class| class["name"].as_str() == Some(filter));
        if classes.is_empty() {
            return Err(format!("class not found: {filter}"));
        }
    }
    let count = json!({"classes":0,"categories":0,"protocols":0,"errors":0,
        "unresolved_stub_names":0,"standalone_stubs":0,"unresolved_standalone_stub_names":0,
        "standalone_stub_contexts":{"nominal":0,"non_nominal":0,"unresolved":0,"unrecognized":0}});
    let mut emitter = Emitter {
        cache,
        images: &images,
        filter,
        queue: VecDeque::new(),
        count,
        out,
    };
    emitter.emit(
        "header",
        json!({"schema":9,
        "scope":if filter.is_some_and(|text| !text.is_empty()) {"class"} else {"image"},
        "class_filter":filter,"image_count":images.len()}),
    )?;
    for item in &images {
        emitter.emit("image", item.clone())?;
    }
    emitter.classes(classes)?;
    if filter.is_none() {
        protocol_roots(image, &mut emitter.queue)?;
    }
    category_stage::emit(&mut emitter, image, symbols)?;
    if filter.is_none() {
        data_literals::visit(image, cache, |row| emitter.record("literal", row))?;
        collection_literals::visit(image, cache, |row| emitter.record("collection", row))?;
        number_literals::visit(image, cache, |row| emitter.record("number", row))?;
        objc_references::visit(image, cache, |row| emitter.record("reference", row))?;
    }
    emitter.protocol_graph()?;
    let errors = emitter.count["errors"].as_u64().expect("summary counter");
    let count = std::mem::take(&mut emitter.count);
    emitter.emit("summary", count)?;
    Ok(errors)
}
