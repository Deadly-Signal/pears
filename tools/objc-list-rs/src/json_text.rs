// SPDX-License-Identifier: MIT
//! Carry Python's surrogateescape text through Rust's scalar-only strings.
use serde_json::ser::{Formatter, Serializer};
use serde_json::Value;
use std::io::{self, Write};

const BASE: u32 = 0xf0000;
const QUOTE: char = '\u{f0080}';

fn reserved(ch: char) -> bool {
    (BASE..=u32::from(QUOTE)).contains(&u32::from(ch))
}

fn valid(out: &mut String, text: &str) {
    for ch in text.chars() {
        if reserved(ch) {
            out.push(QUOTE);
        }
        out.push(ch);
    }
}

pub fn decode(mut bytes: &[u8]) -> String {
    if let Ok(text) = std::str::from_utf8(bytes) {
        if !text.as_bytes().contains(&0xf3) {
            return text.to_owned();
        }
    }
    let mut result = String::with_capacity(bytes.len());
    loop {
        match std::str::from_utf8(bytes) {
            Ok(text) => {
                valid(&mut result, text);
                return result;
            }
            Err(error) => {
                let (prefix, tail) = bytes.split_at(error.valid_up_to());
                valid(&mut result, std::str::from_utf8(prefix).unwrap());
                let size = error.error_len().unwrap_or(tail.len());
                for &byte in &tail[..size] {
                    result.push(char::from_u32(BASE + u32::from(byte - 0x80)).unwrap());
                }
                bytes = &tail[size..];
            }
        }
    }
}

pub fn char_indices(text: &str) -> impl Iterator<Item = (usize, char)> + '_ {
    let mut chars = text.char_indices();
    std::iter::from_fn(move || {
        let (index, ch) = chars.next()?;
        Some((
            index,
            if ch == QUOTE {
                chars.next().map_or(ch, |(_, ch)| ch)
            } else {
                ch
            },
        ))
    })
}

pub fn surrogate(text: &str) -> Option<u32> {
    let ch = text.chars().next()?;
    (reserved(ch) && ch != QUOTE).then(|| 0xdc80 + u32::from(ch) - BASE)
}

/// Match Python stderr's backslashreplace handling of unpaired surrogates.
pub fn diagnostic(text: &str) -> String {
    use std::fmt::Write;
    let mut result = String::with_capacity(text.len());
    for (index, ch) in char_indices(text) {
        if let Some(code) = surrogate(&text[index..]) {
            write!(result, "\\u{code:04x}").unwrap();
        } else {
            result.push(ch);
        }
    }
    result
}

struct SurrogateFormatter;

impl Formatter for SurrogateFormatter {
    fn write_string_fragment<W: Write + ?Sized>(
        &mut self,
        out: &mut W,
        fragment: &str,
    ) -> io::Result<()> {
        let bytes = fragment.as_bytes();
        if !bytes.contains(&0xf3) {
            return out.write_all(bytes);
        }
        let mut chars = fragment.char_indices();
        let mut start = 0;
        while let Some((offset, ch)) = chars.next() {
            if !reserved(ch) {
                continue;
            }
            out.write_all(&bytes[start..offset])?;
            start = offset + ch.len_utf8();
            if ch == QUOTE {
                chars.next();
            } else {
                write!(out, "\\u{:04x}", 0xdc80 + u32::from(ch) - BASE)?;
            }
        }
        out.write_all(&bytes[start..])
    }
}

/// Write valid Unicode unchanged and emit escaped lone surrogates for bad bytes.
pub fn write(out: &mut impl Write, value: &Value) -> Result<(), serde_json::Error> {
    use serde::Serialize;
    value.serialize(&mut Serializer::with_formatter(out, SurrogateFormatter))
}
