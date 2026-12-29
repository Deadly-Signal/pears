// SPDX-License-Identifier: MIT
use serde::Deserialize;
use std::{collections::HashMap, env, fs, path::Path, process::ExitCode};

mod tui;

const START: &str = "<!-- appkit-progress:start -->";
const END: &str = "<!-- appkit-progress:end -->";

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Phase {
    name: String,
    gates: Vec<Gate>,
}

#[derive(Deserialize)]
#[serde(deny_unknown_fields)]
struct Gate {
    id: String,
    title: String,
    #[serde(default)]
    requires: Vec<String>,
    evidence: Option<String>,
}

fn validate(root: &Path, phases: &[Phase]) -> Result<(), String> {
    if phases.is_empty() {
        return Err("the manifest has no phases".into());
    }
    let mut verified = HashMap::new();
    for phase in phases {
        if phase.name.trim().is_empty() || phase.gates.is_empty() {
            return Err("a phase must have a name and at least one gate".into());
        }
        for gate in &phase.gates {
            if gate.id.trim().is_empty() || gate.title.trim().is_empty() {
                return Err(format!("empty gate ID or title in {}", phase.name));
            }
            let complete = gate.evidence.is_some();
            for dependency in &gate.requires {
                match verified.get(dependency) {
                    None => {
                        return Err(format!(
                            "{} requires an earlier gate: {dependency}",
                            gate.id
                        ))
                    }
                    Some(false) if complete => {
                        return Err(format!("{} requires verified gate {dependency}", gate.id))
                    }
                    Some(_) => {}
                }
            }
            if let Some(evidence) = &gate.evidence {
                let path = root.join(evidence);
                let inside_repo = path.canonicalize().is_ok_and(|path| path.starts_with(root));
                if !inside_repo || !path.is_file() {
                    return Err(format!(
                        "{}: missing repository evidence file {evidence}",
                        gate.id
                    ));
                }
            }
            if verified.insert(&gate.id, complete).is_some() {
                return Err(format!("duplicate gate: {}", gate.id));
            }
        }
    }
    Ok(())
}

fn render(phases: &[Phase]) -> String {
    let mut report =
        String::from("| AppKit milestone | Verified gates | Next gate |\n|---|---|---|\n");
    for phase in phases {
        let (done, total, bar) = phase.progress(10);
        let next = phase.gates.iter().find(|gate| gate.evidence.is_none());
        let next = next.map_or("Complete", |gate| &gate.title);
        report.push_str(&format!(
            "| {} | `{bar}` {}% ({done}/{total}) | {next} |\n",
            phase.name,
            done * 100 / total,
        ));
    }
    report
}

fn update_document(document: &str, report: &str) -> Result<String, String> {
    if document.matches(START).count() != 1 || document.matches(END).count() != 1 {
        return Err("README.md needs exactly one pair of AppKit progress markers".into());
    }
    let (before, after_start) = document.split_once(START).unwrap();
    let (_, after) = after_start
        .split_once(END)
        .ok_or("AppKit progress markers are out of order")?;
    Ok(format!("{before}{START}\n\n{report}\n{END}{after}"))
}

impl Phase {
    fn progress(&self, width: usize) -> (usize, usize, String) {
        let total = self.gates.len();
        let done = self
            .gates
            .iter()
            .filter(|gate| gate.evidence.is_some())
            .count();
        let filled = done * width / total;
        (
            done,
            total,
            format!("{}{}", "█".repeat(filled), "░".repeat(width - filled)),
        )
    }
}

fn load(root: &Path) -> Result<Vec<Phase>, Box<dyn std::error::Error>> {
    let phases: Vec<Phase> =
        serde_json::from_reader(fs::File::open(root.join("AppKit/progress.json"))?)?;
    validate(root, &phases)?;
    Ok(phases)
}

fn run() -> Result<(), Box<dyn std::error::Error>> {
    let args: Vec<_> = env::args().skip(1).collect();
    let mode =
        match args.as_slice() {
            [] => "",
            [mode] if matches!(mode.as_str(), "--write" | "--check" | "--watch") => mode,
            _ => return Err(
                "usage: appkit-progress [--write | --check | --watch] (run from repository root)"
                    .into(),
            ),
        };
    let root = env::current_dir()?.canonicalize()?;
    if mode == "--watch" {
        return tui::watch(&root);
    }
    let phases = load(&root)?;
    let report = render(&phases);
    if mode.is_empty() {
        print!("{report}");
    } else {
        let path = root.join("README.md");
        let old = fs::read_to_string(&path)?;
        let new = update_document(&old, &report)?;
        if mode == "--check" && old != new {
            return Err("README.md progress is stale; run appkit-progress --write".into());
        }
        if mode == "--write" && old != new {
            fs::write(&path, new)?;
        }
    }
    Ok(())
}

fn main() -> ExitCode {
    if let Err(error) = run() {
        eprintln!("appkit-progress: {error}");
        return ExitCode::FAILURE;
    }
    ExitCode::SUCCESS
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn generated_region_preserves_surrounding_content() {
        let doc = format!("before\n{START}\nstale\n{END}\nafter\n");
        let updated = update_document(&doc, "report\n").unwrap();
        assert_eq!(
            updated,
            format!("before\n{START}\n\nreport\n\n{END}\nafter\n")
        );
        assert_eq!(update_document(&updated, "report\n").unwrap(), updated);
        assert!(update_document(&format!("{END}\n{START}"), "").is_err());
    }

    #[test]
    fn a_gate_cannot_verify_before_its_dependency() {
        let phases = serde_json::from_str::<Vec<Phase>>(
            r#"[{"name":"setup","gates":[
                {"id":"plan","title":"Plan"},
                {"id":"build","title":"Build","requires":["plan"],"evidence":"Cargo.toml"}
            ]}]"#,
        )
        .unwrap();
        let error = validate(Path::new(env!("CARGO_MANIFEST_DIR")), &phases).unwrap_err();
        assert!(error.contains("requires verified gate plan"));
    }
}
