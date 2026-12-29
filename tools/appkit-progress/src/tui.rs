// SPDX-License-Identifier: MIT
use crossterm::{
    cursor::{Hide, MoveTo, Show},
    event::{self, Event, KeyCode, KeyEventKind, KeyModifiers},
    execute, queue,
    style::{Color, Print, ResetColor, SetForegroundColor},
    terminal::{self, Clear, ClearType, EnterAlternateScreen, LeaveAlternateScreen},
};
use std::{
    io::{self, IsTerminal, Write},
    path::Path,
    time::Duration,
};

// Restore the caller's terminal on quit and on I/O failures.
struct Screen;

impl Drop for Screen {
    fn drop(&mut self) {
        let _ = execute!(io::stdout(), ResetColor, Show, LeaveAlternateScreen);
        let _ = terminal::disable_raw_mode();
    }
}

fn lines(root: &Path) -> Vec<(Color, String)> {
    let phases = match super::load(root) {
        Ok(phases) => phases,
        Err(error) => return vec![(Color::Red, format!("Cannot load progress: {error}"))],
    };
    let mut lines = Vec::new();
    for phase in phases {
        let (done, total, bar) = phase.progress(16);
        lines.push((
            Color::Cyan,
            format!(
                "{}  {bar}  {}% ({done}/{total})",
                phase.name,
                done * 100 / total
            ),
        ));
        for gate in phase.gates {
            let (color, icon) = if gate.evidence.is_some() {
                (Color::Green, '✓')
            } else {
                (Color::Grey, '○')
            };
            lines.push((color, format!("  {icon} {}", gate.title)));
        }
        lines.push((Color::Reset, String::new()));
    }
    lines
}

pub(super) fn watch(root: &Path) -> Result<(), Box<dyn std::error::Error>> {
    let mut out = io::stdout();
    if !io::stdin().is_terminal() || !out.is_terminal() {
        return Err("--watch requires an interactive terminal".into());
    }
    terminal::enable_raw_mode()?;
    let _screen = Screen;
    execute!(out, EnterAlternateScreen, Hide)?;

    let mut offset = 0usize;
    let mut previous = None;
    loop {
        let (width, height) = terminal::size()?;
        let body_height = usize::from(height.saturating_sub(2));
        let lines = lines(root);
        offset = offset.min(lines.len().saturating_sub(body_height));
        let frame = (width, height, offset, lines);
        if previous.as_ref() != Some(&frame) {
            queue!(out, Clear(ClearType::All))?;
            let mut print = |row, color, text: &str| {
                // Clip to the display width and discard controls from live input.
                let text: String = text
                    .chars()
                    .filter(|ch| !ch.is_control())
                    .take(usize::from(width.saturating_sub(1)))
                    .collect();
                queue!(
                    out,
                    MoveTo(0, row),
                    SetForegroundColor(color),
                    Print(text),
                    ResetColor
                )
            };
            print(0, Color::White, " APPKIT / LIVE PROGRESS")?;
            for (row, (color, line)) in frame.3.iter().skip(offset).take(body_height).enumerate() {
                print(row as u16 + 1, *color, line)?;
            }
            if height > 1 {
                print(
                    height - 1,
                    Color::DarkGrey,
                    " q quit  ·  ↑/↓ scroll  ·  watching AppKit/progress.json",
                )?;
            }
            out.flush()?;
            previous = Some(frame);
        }

        if event::poll(Duration::from_millis(400))? {
            if let Event::Key(key) = event::read()? {
                if key.kind == KeyEventKind::Release {
                    continue;
                }
                match key.code {
                    KeyCode::Char('q') | KeyCode::Esc => return Ok(()),
                    KeyCode::Char('c') if key.modifiers.contains(KeyModifiers::CONTROL) => {
                        return Ok(())
                    }
                    KeyCode::Up => offset = offset.saturating_sub(1),
                    KeyCode::Down => offset = offset.saturating_add(1),
                    _ => {}
                }
            }
        }
    }
}
