// SPDX-License-Identifier: MIT
//! Quoted Objective-C object names and extended block signatures.

use super::super::{Parser, Status};
use serde_json::{json, Value};

impl Parser<'_> {
    /// Parse an object or block after its leading `@` has already been consumed.
    pub(in crate::type_encoding) fn object(
        &mut self,
        start: usize,
        depth: usize,
        named: bool,
    ) -> Value {
        if self.take('?') {
            let signature = if self.peek() == Some('<') {
                Some(self.block_signature(depth))
            } else {
                None
            };
            let complete = signature
                .as_ref()
                .map_or(true, |value| value["complete"] == true);
            let mut fields = json!({"symbol":"@?"});
            if let Some(signature) = signature {
                fields["signature"] = signature;
            }
            return self.node("block", start, complete, fields);
        }

        if !self.take('"') {
            return self.node("object", start, true, json!({"symbol":"@"}));
        }

        let content_start = self.pos;
        while self.peek().is_some_and(|ch| ch != '"') {
            self.pos += 1;
        }
        if self.peek().is_none() {
            let content = self.span(content_start, self.pos).to_owned();
            self.issue(
                Status::Truncated,
                "unterminated_object_name",
                start,
                "quoted object name has no closing quote",
            );
            return self.node(
                "object",
                start,
                false,
                json!({
                    "symbol":"@",
                    "quoted_content":content,
                    "detail":"unterminated quoted object name"
                }),
            );
        }

        let content_end = self.pos;
        let content = self.span(content_start, content_end).to_owned();
        self.pos += 1;
        // In a named record, a bare id may be followed immediately by
        // the next field's quoted label (including an anonymous "" field).
        // A class annotation instead precedes another quote or record end.
        if named
            && !content.contains(['<', '>'])
            && self
                .peek()
                .is_some_and(|c| "^jrnNoORVA@[{(bcislqCISLQfdDBv*tT#:?".contains(c))
        {
            self.pos = content_start - 1;
            return self.node("object", start, true, json!({"symbol":"@"}));
        }
        let (class_name, protocols, malformed) = parse_object_content(&content);
        if malformed {
            self.issue_span(
                Status::Invalid,
                "malformed_object_qualifiers",
                content_start,
                content_end,
                "malformed class/protocol list in quoted object encoding",
            );
        }
        let mut fields = json!({"symbol":"@","quoted_content":content});
        if let Some(class_name) = class_name {
            fields["class_name"] = json!(class_name);
        }
        if !protocols.is_empty() {
            fields["protocols"] = json!(protocols);
        }
        self.node("object", start, true, fields)
    }

    fn block_signature(&mut self, depth: usize) -> Value {
        let start = self.pos;
        self.pos += 1; // '<'

        if self.peek().is_none() {
            self.issue(
                Status::Truncated,
                "missing_block_close",
                start,
                "block signature is missing closing '>'",
            );
            return json!({
                "raw":self.span(start,self.pos),"return_type":null,"self_type":null,
                "parameters":[],"complete":false
            });
        }
        if self.take('>') {
            self.issue_span(
                Status::Invalid,
                "empty_block_signature",
                start,
                self.pos,
                "block signature is empty",
            );
            return json!({
                "raw":self.span(start,self.pos),"return_type":null,"self_type":null,
                "parameters":[],"complete":true
            });
        }

        let return_type = self.ty(depth);
        if self.peek().is_none() {
            self.issue(
                Status::Truncated,
                "missing_block_close",
                start,
                "block signature is missing self and closing '>'",
            );
            return json!({
                "raw":self.span(start,self.pos),"return_type":return_type,"self_type":null,
                "parameters":[],"complete":false
            });
        }
        if self.take('>') {
            self.issue_span(
                Status::Invalid,
                "missing_block_self",
                start,
                self.pos,
                "block signature is missing its '@?' self type",
            );
            return json!({
                "raw":self.span(start,self.pos),"return_type":return_type,"self_type":null,
                "parameters":[],"complete":true
            });
        }

        let self_start = self.pos;
        let self_type = self.ty(depth);
        let valid_self = self_type["kind"] == "block"
            && self_type["signature"].is_null()
            && self_type["raw"] == "@?";
        if !valid_self {
            let bad_end = self_type["end"].as_u64().unwrap_or(self.pos as u64) as usize;
            self.issue_span(
                Status::Invalid,
                "invalid_block_self",
                self_start,
                bad_end,
                "block signature self type must be '@?'",
            );
        }

        let mut parameters = Vec::new();
        while self.peek().is_some_and(|ch| ch != '>') {
            let old_pos = self.pos;
            parameters.push(self.ty(depth));
            if self.pos == old_pos {
                break;
            }
        }
        let closed = self.take('>');
        if !closed {
            self.issue(
                Status::Truncated,
                "missing_block_close",
                start,
                "block signature is missing closing '>'",
            );
        }
        let complete = closed
            && return_type["complete"] == true
            && self_type["complete"] == true
            && parameters.iter().all(|item| item["complete"] == true);
        json!({
            "raw":self.span(start,self.pos),
            "return_type":return_type,
            "self_type":self_type,
            "parameters":parameters,
            "complete":complete
        })
    }
}

fn parse_object_content(content: &str) -> (Option<&str>, Vec<&str>, bool) {
    if content.is_empty() {
        return (None, Vec::new(), true);
    }
    let mut class_name = None;
    let mut index = 0;
    if !content.starts_with('<') {
        if let Some(angle) = content.find('<') {
            class_name = Some(&content[..angle]);
            index = angle;
        } else {
            class_name = Some(content);
            index = content.len();
        }
    }
    let mut protocols = Vec::new();
    while index < content.len() {
        if content.as_bytes()[index] != b'<' {
            return (class_name, protocols, true);
        }
        let Some(relative_end) = content[index + 1..].find('>') else {
            return (class_name, protocols, true);
        };
        let end = index + 1 + relative_end;
        let protocol = &content[index + 1..end];
        if protocol.is_empty() || protocol.contains('<') {
            return (class_name, protocols, true);
        }
        protocols.push(protocol);
        index = end + 1;
    }
    (class_name, protocols, false)
}
