// SPDX-License-Identifier: MIT
//! Schema-9 category and standalone Swift-stub emission.

use super::Emitter;
use crate::{categories, macho::Image, swift_stubs, symbols::ClassSymbols};
use serde_json::{json, Value};
use std::io::Write;

fn emit_error<W: Write>(
    emitter: &mut Emitter<'_, W>,
    label: &str,
    error: String,
) -> Result<(), String> {
    let value = emitter.error(label, error);
    emitter.emit("error", value)
}

/// Emit category records and independent entries from `__objc_stublist`.
pub(super) fn emit<W: Write>(
    emitter: &mut Emitter<'_, W>,
    image: &Image<'_>,
    symbols: Option<&ClassSymbols>,
) -> Result<(), String> {
    let info = categories::image_info(image)?;
    emitter.emit("category_image_info", info.clone())?;

    let records = categories::section_categories(image)?;
    let standalone = swift_stubs::section_stubs(image)?;

    let empty_symbols = ClassSymbols::default();
    let symbols = symbols.unwrap_or(&empty_symbols);
    let has_class_properties = info["has_category_class_properties"]
        .as_bool()
        .unwrap_or(false);
    for (address, kind, sections) in records {
        let mut item = match categories::category_record(
            emitter.cache,
            address,
            has_class_properties,
            kind,
            symbols,
        ) {
            Ok(item) => item,
            Err(error) => {
                emit_error(emitter, &format!("category.{address:#x}"), error)?;
                continue;
            }
        };
        item["sections"] = json!(sections);
        if kind == "swift_stub"
            && item["class"]["address"].as_str().is_some()
            && item["class"]["name"].is_null()
        {
            emitter.increment("unresolved_stub_names");
        }
        if emitter
            .filter
            .is_some_and(|filter| item["class"]["name"].as_str() != Some(filter))
        {
            continue;
        }

        if kind == "swift_stub" {
            if let Some(contexts) = item["class"]["swift_type"]["contexts"].as_array_mut() {
                for context in contexts.iter_mut() {
                    if context["generic"].as_bool() != Some(true) {
                        continue;
                    }
                    let descriptor = super::address(&context["address"]);
                    let signature = crate::swift_generic::signature(emitter.cache, descriptor);
                    match signature {
                        Ok(value) => context["generic_signature"] = value,
                        Err(error) => {
                            let problem = emitter.error(
                                &format!(
                                    "swift_generic.{}",
                                    context["address"].as_str().unwrap_or("")
                                ),
                                error,
                            );
                            emitter.emit("error", problem)?;
                        }
                    }
                }
            }
        }
        for key in ["instance_methods", "class_methods"] {
            if let Err(error) = super::annotate(&mut item[key]["lists"], emitter.images) {
                emit_error(emitter, &format!("category.{key}"), error)?;
            }
        }
        for key in ["protocols", "instance_properties", "class_properties"] {
            if !item[key].is_null() {
                if let Err(error) = super::annotate(&mut item[key], emitter.images) {
                    emit_error(emitter, &format!("category.{key}"), error)?;
                }
            }
        }
        emitter.queue.extend(super::list_refs(&item["protocols"]));
        emitter.emit("category", json!({"metadata": item}))?;
        emitter.increment("categories");
    }

    for (address, slots) in standalone {
        let mut item =
            match categories::class_reference(emitter.cache, address, "swift_stub", symbols) {
                Ok(item) => item,
                Err(error) => {
                    emit_error(emitter, &format!("stub.{address:#x}"), error)?;
                    continue;
                }
            };
        if item["name"].is_null() {
            emitter.increment("unresolved_standalone_stub_names");
        }
        if emitter
            .filter
            .is_some_and(|filter| item["name"].as_str() != Some(filter))
        {
            continue;
        }
        item["slots"] = Value::Array(slots);
        let initializer = super::address(&item["initializer_address"]);
        let details = crate::swift_stub::descriptor_details(emitter.cache, initializer);
        let status = details["context_status"].as_str().unwrap_or("unrecognized");
        emitter.count["standalone_stub_contexts"][status] = json!(
            emitter.count["standalone_stub_contexts"][status]
                .as_u64()
                .unwrap_or(0)
                + 1
        );
        item["descriptor_details"] = details;
        emitter.emit("stub", json!({"metadata": item}))?;
        emitter.increment("standalone_stubs");
    }
    Ok(())
}
