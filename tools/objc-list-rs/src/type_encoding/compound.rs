// SPDX-License-Identifier: MIT
//! Compound Objective-C type encodings.
mod object;

use serde_json::{json, Value};

use super::{Parser, Status};
use Status::{Invalid, Truncated, Unknown};

impl<'a> Parser<'a> {
    pub(super) fn array(&mut self, start: usize, depth: usize) -> Value {
        let length_start = self.pos;
        let length_text = self.digits();
        if length_text.is_empty() {
            self.issue(
                Unknown,
                "unsupported_array_length",
                start,
                "array encoding has no decimal element count",
            );
            if let Some(close) = self.matching_close(start) {
                self.pos = close + 1;
                return self.unknown(start, true, '[', "array without element count");
            }
            self.pos = self.end();
            self.issue(
                Truncated,
                "missing_array_close",
                start,
                "array encoding is missing closing ']'",
            );
            return self.unknown(start, false, '[', "array without element count or close");
        }
        let length = self.number(
            length_text,
            length_start,
            "invalid_array_length",
            "array length is not a valid decimal integer",
            false,
        );
        if self.pos == self.end() {
            self.issue(
                Truncated,
                "missing_array_close",
                start,
                "array is missing its element and closing ']'",
            );
            return self.node(
                "array",
                start,
                false,
                json!({
                    "symbol":"[","length":length,"length_text":length_text
                }),
            );
        }
        if self.take(']') {
            self.issue(
                Unknown,
                "missing_array_element",
                start,
                "array has no element type; refusing to guess it",
            );
            return self.node(
                "array",
                start,
                true,
                json!({
                    "symbol":"[","length":length,"length_text":length_text,
                    "detail":"missing array element type"
                }),
            );
        }

        let element = self.ty(depth);
        if self.take(']') {
            let complete = element["complete"] == true;
            return self.node(
                "array",
                start,
                complete,
                json!({
                    "symbol":"[","length":length,"length_text":length_text,"inner":element
                }),
            );
        }
        let Some(close) = self.matching_close(start) else {
            let unparsed = self.span(self.pos, self.end());
            self.pos = self.end();
            self.issue(
                Truncated,
                "missing_array_close",
                start,
                "array encoding is missing closing ']'",
            );
            return self.node(
                "array",
                start,
                false,
                json!({
                    "symbol":"[","length":length,"length_text":length_text,
                    "inner":element,"unparsed":unparsed
                }),
            );
        };
        // An incomplete element such as '^]' can consume the delimiter.
        // Never rewind into the element or slice a reversed byte range.
        if close < self.pos {
            self.issue(
                Invalid,
                "invalid_array_element",
                start,
                "array element consumed closing ']'",
            );
            return self.node(
                "array",
                start,
                false,
                json!({"symbol":"[","length":length,
                "length_text":length_text,"inner":element}),
            );
        }
        let unparsed = self.span(self.pos, close);
        self.issue_span(
            Invalid,
            "unexpected_array_content",
            self.pos,
            close,
            "unexpected characters before array closing ']'",
        );
        self.pos = close + 1;
        let complete = element["complete"] == true;
        self.node(
            "array",
            start,
            complete,
            json!({
                "symbol":"[","length":length,"length_text":length_text,
                "inner":element,"unparsed":unparsed
            }),
        )
    }

    pub(super) fn record(&mut self, start: usize, open: char, depth: usize) -> Value {
        let close = if open == '{' { '}' } else { ')' };
        let kind = if open == '{' { "struct" } else { "union" };
        let tag_start = self.pos;
        let mut angle_depth = 0usize;
        while let Some(ch) = self.peek() {
            if ch == '<' {
                angle_depth += 1;
            } else if ch == '>' && angle_depth > 0 {
                angle_depth -= 1;
            } else if angle_depth == 0 && (ch == '=' || ch == close) {
                break;
            }
            self.pos += 1;
        }
        let tag = self.span(tag_start, self.pos);
        if self.pos == self.end() {
            self.issue(
                Truncated,
                "missing_record_close",
                start,
                format!("{kind} encoding is missing closing {close:?}"),
            );
            return self.node(
                kind,
                start,
                false,
                json!({"tag":tag,"has_body":false,"members":[]}),
            );
        }
        if self.take(close) {
            return self.node(
                kind,
                start,
                true,
                json!({"tag":tag,"has_body":false,"members":[]}),
            );
        }

        self.pos += 1; // '='
        let mut members: Vec<Value> = Vec::new();
        let mut closed = false;
        while let Some(ch) = self.peek() {
            if ch == close {
                self.pos += 1;
                closed = true;
                break;
            }
            if ch == '"' {
                let quote_start = self.pos;
                self.pos += 1;
                let content_start = self.pos;
                while self.peek().is_some_and(|c| c != '"') {
                    self.pos += 1;
                }
                if self.pos == self.end() {
                    let content = self.span(content_start, self.pos);
                    self.issue(
                        Truncated,
                        "unterminated_field_name",
                        quote_start,
                        "quoted field name has no closing quote",
                    );
                    members.push(self.node(
                        "field_name",
                        quote_start,
                        false,
                        json!({
                            "name":content,"detail":"unterminated field name"
                        }),
                    ));
                    break;
                }
                let content = self.span(content_start, self.pos);
                self.pos += 1;
                members.push(self.node("field_name", quote_start, true, json!({"name":content})));
                continue;
            }
            if matches!(ch, ']' | ')' | '}') {
                let bad_start = self.pos;
                self.pos += 1;
                self.issue(
                    Invalid,
                    "mismatched_delimiter",
                    bad_start,
                    format!("unexpected closing {ch:?} in {kind} body"),
                );
                members.push(self.unknown(bad_start, false, ch, "mismatched closing delimiter"));
                continue;
            }
            let named = members.last().is_some_and(|m| m["kind"] == "field_name");
            let member = self.field_type(depth, named);
            if member.is_null() {
                break;
            }
            members.push(member);
        }
        if !closed {
            self.issue(
                Truncated,
                "missing_record_close",
                start,
                format!("{kind} encoding is missing closing {close:?}"),
            );
        }
        self.node(
            kind,
            start,
            closed,
            json!({
                "tag":tag,"has_body":true,"members":members
            }),
        )
    }

    pub(super) fn bitfield(&mut self, start: usize) -> Value {
        let width_start = self.pos;
        let width_text = self.digits();
        if width_text.is_empty() {
            let status = self.incomplete_status();
            let message = if status == Truncated {
                "bitfield is missing its decimal width"
            } else {
                "bitfield width is not a decimal number"
            };
            self.issue(status, "missing_bitfield_width", start, message);
            return self.node(
                "bitfield",
                start,
                false,
                json!({
                    "symbol":"b","width":null,"width_text":"","detail":"missing bitfield width"
                }),
            );
        }
        let width = self.number(
            width_text,
            width_start,
            "invalid_bitfield_width",
            "bitfield width is not a valid decimal integer",
            false,
        );
        self.node(
            "bitfield",
            start,
            true,
            json!({
                "symbol":"b","width":width,"width_text":width_text
            }),
        )
    }

    fn matching_close(&self, start: usize) -> Option<usize> {
        let mut stack = Vec::new();
        let mut index = start;
        while index < self.end() {
            let ch = self.char_at(index)?;
            if ch == '"' {
                index += 1;
                let mut terminated = false;
                while index < self.end() {
                    let quoted = self.char_at(index)?;
                    index += 1;
                    if quoted == '"' {
                        terminated = true;
                        break;
                    }
                }
                if !terminated {
                    return None;
                }
                continue;
            }
            match ch {
                '[' => stack.push(']'),
                '{' => stack.push('}'),
                '(' => stack.push(')'),
                ']' | '}' | ')' => {
                    if stack.pop() != Some(ch) {
                        return None;
                    }
                    if stack.is_empty() {
                        return Some(index);
                    }
                }
                _ => {}
            }
            index += 1;
        }
        None
    }
}
