// SPDX-License-Identifier: MIT
//! Apple Objective-C method encodings, preserving partial nodes and diagnostics.
mod compound;

use serde_json::{json, Value};
use unicode_general_category::{get_general_category, GeneralCategory};

#[derive(Clone, Copy, PartialEq, Eq, PartialOrd, Ord)]
enum Status {
    Ok,
    Unknown,
    Invalid,
    Truncated,
}
use Status::{Invalid, Truncated, Unknown};

struct Parser<'a> {
    raw: &'a str,
    // Index by Unicode scalar, as the reference does, while borrowing raw spans.
    offsets: Vec<usize>,
    pos: usize,
    status: Status,
    issues: Vec<Value>,
}

impl<'a> Parser<'a> {
    fn span(&self, start: usize, end: usize) -> &'a str {
        &self.raw[self.offsets[start]..self.offsets[end]]
    }

    fn end(&self) -> usize {
        self.offsets.len() - 1
    }

    fn peek(&self) -> Option<char> {
        self.char_at(self.pos)
    }

    fn char_at(&self, index: usize) -> Option<char> {
        crate::json_text::char_indices(&self.raw[self.offsets[index]..])
            .next()
            .map(|(_, ch)| ch)
    }

    fn take(&mut self, ch: char) -> bool {
        if self.peek() == Some(ch) {
            self.pos += 1;
            true
        } else {
            false
        }
    }

    fn digits(&mut self) -> &'a str {
        let start = self.pos;
        while self.peek().is_some_and(|ch| ch.is_ascii_digit()) {
            self.pos += 1;
        }
        self.span(start, self.pos)
    }

    fn issue(&mut self, status: Status, code: &str, start: usize, message: impl AsRef<str>) {
        self.issue_span(status, code, start, self.pos, message);
    }

    fn issue_span(
        &mut self,
        status: Status,
        code: &str,
        start: usize,
        end: usize,
        message: impl AsRef<str>,
    ) {
        self.status = self.status.max(status);
        self.issues
            .push(json!({"code":code,"offset":start,"end":end,"message":message.as_ref()}));
    }

    fn incomplete_status(&self) -> Status {
        if self.pos == self.end() {
            Truncated
        } else {
            Invalid
        }
    }

    fn node(&self, kind: &str, start: usize, complete: bool, fields: Value) -> Value {
        let mut node = json!({"kind":kind,"raw":self.span(start,self.pos),
            "start":start,"end":self.pos,"complete":complete});
        if let Value::Object(fields) = fields {
            node.as_object_mut().unwrap().extend(fields);
        }
        node
    }

    fn unknown(&self, start: usize, complete: bool, symbol: char, detail: &str) -> Value {
        self.node(
            "unknown",
            start,
            complete,
            json!({"symbol":symbol,"detail":detail}),
        )
    }

    fn number(
        &mut self,
        text: &str,
        start: usize,
        code: &str,
        message: &str,
        negative: bool,
    ) -> Value {
        // Python's decimal conversion caps the number of input digits at 4,300.
        if text.len() > 4300 {
            self.issue(Invalid, code, start, message);
            return Value::Null;
        }
        let digits = text.trim_start_matches('0');
        if digits.is_empty() {
            return json!(0);
        }
        let number = if negative {
            format!("-{digits}").parse()
        } else {
            digits.parse()
        };
        Value::Number(number.expect("normalized decimal integer"))
    }

    fn ty(&mut self, depth: usize) -> Value {
        self.field_type(depth, false)
    }

    fn field_type(&mut self, depth: usize, named: bool) -> Value {
        let Some(ch) = self.peek() else {
            return Value::Null;
        };
        let start = self.pos;
        self.pos += 1;
        if depth == 128 {
            self.issue(
                Invalid,
                "nesting_too_deep",
                start,
                "type nesting exceeds parser depth limit",
            );
            return self.unknown(start, false, ch, "nesting too deep");
        }
        let depth = depth + 1;
        if matches!(
            ch,
            '^' | 'j' | 'r' | 'n' | 'N' | 'o' | 'O' | 'R' | 'V' | 'A'
        ) {
            let (kind, code, message) = match ch {
                '^' => (
                    "pointer",
                    "missing_pointee",
                    "pointer is missing its pointee type",
                ),
                'j' => (
                    "complex",
                    "missing_complex_base",
                    "complex type is missing its element type",
                ),
                _ => (
                    "qualified",
                    "missing_qualified_type",
                    "qualifier is not followed by a type",
                ),
            };
            let mut fields = json!({});
            if kind == "qualified" {
                while self.peek().is_some_and(|c| "rnNoORVA".contains(c)) {
                    self.pos += 1;
                }
                fields["qualifiers"] =
                    json!(self.span(start, self.pos).chars().collect::<Vec<_>>());
            }
            // A missing pointee must not swallow frame/offset digits,
            // the next field name, or a containing aggregate's delimiter.
            if ch == '^'
                && self
                    .peek()
                    .is_some_and(|c| c.is_ascii_digit() || "])}>\"+-".contains(c))
            {
                self.issue(Unknown, code, start, message);
                return self.node(kind, start, false, fields);
            }
            let inner = self.field_type(depth, named);
            let complete = inner["complete"] == true;
            if inner.is_null() {
                self.issue(Truncated, code, start, message);
            } else {
                fields["inner"] = inner;
            }
            return self.node(kind, start, complete, fields);
        }
        match ch {
            '@' => return self.object(start, depth, named),
            '[' => return self.array(start, depth),
            '{' | '(' => return self.record(start, ch, depth),
            'b' => return self.bitfield(start),
            _ => {}
        }
        let name = match ch {
            'c' => "char",
            'i' => "int",
            's' => "short",
            'l' => "long (legacy encoding; width depends on target)",
            'q' => "long long",
            'C' => "unsigned char",
            'I' => "unsigned int",
            'S' => "unsigned short",
            'L' => "unsigned long (legacy encoding; width depends on target)",
            'Q' => "unsigned long long",
            'f' => "float",
            'd' => "double",
            'D' => "long double",
            'B' => "bool",
            'v' => "void",
            '*' => "char *",
            't' => "__int128",
            'T' => "unsigned __int128",
            '#' => return self.node("class", start, true, json!({"symbol":ch,"name":"Class"})),
            ':' => return self.node("selector", start, true, json!({"symbol":ch,"name":"SEL"})),
            ' ' => {
                let detail = "Clang did not encode the concrete builtin type";
                self.issue(Unknown, "opaque_builtin", start, detail);
                return self.node(
                    "opaque_builtin",
                    start,
                    false,
                    json!({"symbol":ch,"detail":detail}),
                );
            }
            '?' => {
                return self.node(
                    "function",
                    start,
                    true,
                    json!({"symbol":ch,"name":"function type (also used as unknown type)"}),
                )
            }
            '0'..='9' => {
                self.digits();
                self.issue(
                    Unknown,
                    "unexpected_digits",
                    start,
                    "digit sequence is not valid in type position",
                );
                return self.unknown(start, true, ch, "decimal digits in type position");
            }
            _ => {
                self.issue(
                    Unknown,
                    "unknown_token",
                    start,
                    format!(
                        "unknown type encoding character {}",
                        character_repr(ch, self.span(start, start + 1))
                    ),
                );
                return self.unknown(start, true, ch, "unknown type token");
            }
        };
        self.node("primitive", start, true, json!({"symbol":ch,"name":name}))
    }

    fn method(mut self) -> Value {
        let mut return_type = Value::Null;
        let mut frame_size = Value::Null;
        let mut frame_size_text = None;
        let mut arguments = Vec::new();
        if self.raw.is_empty() {
            self.issue(Invalid, "empty_input", 0, "empty method type encoding");
        } else {
            if self.peek().is_some_and(|ch| ch.is_ascii_digit()) {
                self.issue(
                    Unknown,
                    "missing_return_type",
                    0,
                    "return type encoding is absent; source type is unknown",
                );
            } else {
                return_type = self.ty(0);
            }
            let start = self.pos;
            let digits = self.digits();
            if digits.is_empty() {
                self.issue(
                    self.incomplete_status(),
                    "missing_frame_size",
                    start,
                    "method type encoding is missing frame size digits",
                );
            } else {
                frame_size_text = Some(digits);
                frame_size = self.number(
                    digits,
                    start,
                    "invalid_frame_size",
                    "method frame size is not a valid decimal integer",
                    false,
                );
                while self.peek().is_some() {
                    let start = self.pos;
                    let ty = self.ty(0);
                    let register_hint = self.take('+');
                    let sign = self.pos;
                    let negative = self.take('-');
                    let digits_start = self.pos;
                    let digits = self.digits();
                    let (offset, offset_text) = if digits.is_empty() {
                        self.issue(
                            self.incomplete_status(),
                            "missing_argument_offset",
                            digits_start,
                            "method argument is missing its decimal offset",
                        );
                        (Value::Null, None)
                    } else {
                        (
                            self.number(
                                digits,
                                digits_start,
                                "invalid_argument_offset",
                                "method argument offset is not a valid decimal integer",
                                negative,
                            ),
                            Some(self.span(sign, self.pos)),
                        )
                    };
                    let mut argument = json!({"raw":self.span(start,self.pos),
                        "offset":offset,"offset_text":offset_text,"register_hint":register_hint});
                    argument["type"] = ty;
                    arguments.push(argument);
                    if offset_text.is_none() {
                        break;
                    }
                }
            }
        }
        let status = match self.status {
            Status::Ok => "ok",
            Unknown => "unknown",
            Invalid => "invalid",
            Truncated => "truncated",
        };
        let mut result = json!({"raw":self.raw,"frame_size":frame_size,
            "frame_size_text":frame_size_text,"status":status,
            "remainder":self.span(self.pos,self.end())});
        result["return_type"] = return_type;
        result["arguments"] = Value::Array(arguments);
        result["issues"] = Value::Array(self.issues);
        result
    }
}

fn character_repr(ch: char, raw: &str) -> String {
    if let Some(code) = crate::json_text::surrogate(raw) {
        return format!("'\\u{code:04x}'");
    }
    match ch {
        '\'' => "\"'\"".into(),
        '\\' => "'\\\\'".into(),
        '\n' => "'\\n'".into(),
        '\r' => "'\\r'".into(),
        '\t' => "'\\t'".into(),
        ch if ch != ' '
            && matches!(
                get_general_category(ch),
                GeneralCategory::Control
                    | GeneralCategory::Format
                    | GeneralCategory::PrivateUse
                    | GeneralCategory::Unassigned
                    | GeneralCategory::SpaceSeparator
                    | GeneralCategory::LineSeparator
                    | GeneralCategory::ParagraphSeparator
            ) =>
        {
            let code = u32::from(ch);
            match code {
                0..=0xff => format!("'\\x{code:02x}'"),
                0x100..=0xffff => format!("'\\u{code:04x}'"),
                _ => format!("'\\U{code:08x}'"),
            }
        }
        _ => format!("'{ch}'"),
    }
}

pub fn method(raw: Option<&str>) -> Value {
    let Some(raw) = raw else {
        return json!({"raw":null,"status":"missing","return_type":null,
            "frame_size":null,"frame_size_text":null,"arguments":[],"remainder":"",
            "issues":[{"kind":"missing","code":"missing_type_encoding",
                "message":"method type encoding string is null","start":0,"end":0}]});
    };
    parser(raw).method()
}

fn parser(raw: &str) -> Parser<'_> {
    let offsets = crate::json_text::char_indices(raw)
        .map(|(index, _)| index)
        .chain([raw.len()])
        .collect();
    Parser {
        raw,
        offsets,
        pos: 0,
        status: Status::Ok,
        issues: Vec::new(),
    }
}

pub fn single(raw: &str) -> Value {
    let mut parser = parser(raw);
    let ty = parser.ty(0);
    if raw.is_empty() {
        parser.issue(Invalid, "empty_input", 0, "empty type encoding");
    } else if parser.pos < parser.end() {
        parser.issue_span(
            Invalid,
            "trailing_data",
            parser.pos,
            parser.end(),
            "unexpected data after the first type",
        );
    }
    let status = match parser.status {
        Status::Ok => "ok",
        Unknown => "unknown",
        Invalid => "invalid",
        Truncated => "truncated",
    };
    let mut result =
        json!({"raw":raw,"status":status,"remainder":parser.span(parser.pos,parser.end())});
    result["type"] = ty;
    result["issues"] = Value::Array(parser.issues);
    result
}

#[cfg(test)]
mod tests {
    use super::*;
    #[test]
    fn opaque_builtin_is_one_token() {
        let parsed = method(Some("v32@0:8^ 16@24"));
        assert_eq!(parsed["status"], "unknown");
        assert_eq!(parsed["issues"][0]["code"], "opaque_builtin");
        assert_eq!(parsed["arguments"][2]["offset"], 16);
        assert_eq!(parsed["arguments"][2]["type"]["inner"]["raw"], " ");
        assert_eq!(parsed["arguments"][3]["offset"], 24);
        let record = single("{Payload=f  [4 ]i}");
        assert_eq!(record["issues"].as_array().unwrap().len(), 3);
        assert_eq!(record["remainder"], "");
    }
    #[test]
    fn missing_pointee_preserves_boundaries() {
        let parsed = method(Some("r^32@0:8^16^f24"));
        assert_eq!(parsed["status"], "unknown");
        assert_eq!(parsed["frame_size"], 32);
        assert_eq!(parsed["arguments"][2]["offset"], 16);
        assert_eq!(parsed["arguments"][3]["type"]["raw"], "^f");
        for encoding in ["[4^]", "{X=\"a\"^\"b\"i}", "{X=^}"] {
            let parsed = single(encoding);
            assert_eq!(parsed["status"], "unknown");
            assert_eq!(parsed["remainder"], "");
        }
    }
}
