# Decompile and reimplement AppKit framework. Goal is to cover 100% of it.
### Target macOS version: 26 (Tahoe) x86-64. If you don't know, webseach.
### os.dmg: osfile/os.dmg

# General Rules
- Default chat language: English (US)
- Read `README.md` and others docs.
- There are no time constraints.
- You MUST NEVER use scripted Python/sed commands to edit source files. Use your edit tool properly.
- Never hardcode user home dirs anywhere in the code.
- Keep your responses concise by default.
- Be systematic.
- Prefer `rg` over `grep`.
- Ensure you code is best suited for long-term usage.
- **Ensure to always add `// TODO: ...` type comments when that piece of code is not 100% implemented, so you can grep for them later and see the remaining work to do.**
- Ensure your code is complete.
- Fix compiler warnings whenever you can.
- Always commit README and AGENTS.
- Always grep `[ ]` in `todo.md` to ensure nothing is stale/outdated.
- All risky implementations are accepted.
- Never hardcode `/tmp/opencode`.
- Subagent should **not** spawn another subagent.
- Comparison screenshots can go on a `screenshots/` dir.
- Always websearch when uncertain.
- Use `QEMU MCP` to boot VMs and always take desktop ppms to `/tmp/opencode/`, keeping only the last three ppm screenshots.
- Our code must work anywhere, so generalize whenever possible.
- Always keep source files organized into smaller, auditable files.
- Always keep `todo.md` and `README.md` updated.
- Prefer updating existing docs/todo sections over appending new content.
- Measure your code performance and optimize it if it is unexpectedly too slow.
- Always clean-up all old stale temp files/folders from `temp/`.
- Always update total AppKit source lines of code in README (including .c, .h and .m files, excluding all tests files). Use the dedicated python script for counting LoC.
- Always keep your code well commented.
- AppKit rewrite goes to `AppKit/`.
- Peek at `~/pearOS-XNU-Edition`.
- Make every doc `md` concise. Prefer updating over appending new content or making huge files.
- Always document any important info you find along the way.
- Always document the approach you are going to take.
- For ABI and first-window work, separate static export/type evidence from
  runtime behavior; do not boot another guest until framework code and the
  desktop import surface are ready for the full acceptance run.
- For each ABI pass, record the evidence source and the exact target artifact
  used by each static comparison; never label reference-only or stale-stage
  matches as repository runtime compatibility.
- After changing the framework link composition, refresh both the raw method
  comparison and the desktop import classification against that exact binary.
- During an active ABI and first-window pass, advance at least five concise
  `todo.md` items and make a signed partial commit with gathered evidence.
- Don't update this file unless user explicitly asks to.
- You can use up to 20 `OpenAI GPT-6 Luna ('medium' reasoning effort level)` subagents to help on long implementations/audits. Use that exact model ID by default, fallback to another if unavailable.
- Give subagents highly detailed instructions of what they should/shouldn't do, with good context.
- Add detailed reimplementation complemeteness progress bars with percentage to README.
- Your code is MIT license. Always add the `SPDX-License-Identifier: MIT` to our own code header comments.
- Do simple, concise meaningful sanity check tests, host tests, visual test. Don't need to add many tests.
- Properly credit any external open source project we use here.
- Do not create multiple unnecessary/irrelevant docs.
- Always prefer things to be auto-growable over fixed values whenever possible.
- Always keep all doc files updated, never stale.
- Make todo.md in repo root and each item must be short and concise with a `[ ]` checkbox at the beginning. Update to `[x]` when it's completed.
- Use C/C++/Objective-C/C++. Python scripts for tests, Rust/C++ for our own tools. `sh` files for builds. Use Rust tools default and deprecate Python ones.
- Use PureDarwin's toolchain. Look at `~/pearOS-XNU-Edition`.
- Make repo directory layout as organized as possible.
- Add a proper dedicated detailed debugging stack to your code early, that can be toggable via env, instead of raw `printf`/`sprintf`s over the code.
- Keep your code with clear functions/variable names.
- Always document important things you find in `docs/` of each component.

## Git Usage Rules
- You can commit and push without user confirmation.
- Never change local git identity, never use another identity when committing on this repo. Use local identity for every commit.
- You must never commit/push or include Apple or any other closed source binary/file. Keep them in cached root dir like `temp/`
- Git commit always must use `-s` argument. Commit style:
```bash
<type>(<optional scope>): <description>
<body>
<footer(s)>
```

## Binary & Objective-C RE

When inspecting macOS frameworks or `dyld_shared_cache` binaries in this workspace:

### 1. Find Objective-C Class Headers & Method Addresses (`ipsw` Skill/Tool)
Do not run `class-dump` on standalone dylibs extracted from the cache (their selector tables reside in the main cache). Query the `dyld_shared_cache` directly:
```bash
ipsw class-dump temp/dyld-local/dyld_shared_cache_x86_64h <FrameworkName> --class <ClassName> --re -V
```

### 2. Disassemble Functions (`rizin`)
`ipsw dyld disass` only supports `arm64`. For `x86_64h` binaries, disassemble the extracted dylib at the virtual address obtained from `ipsw`:
```bash
rizin -q -e bin.strings=false -e scr.color=0 -c "s <VADDR>; af; pdf" temp/extracted/<FrameworkName> 2>/dev/null
```
- Prefer using `ipsw` tool instead of `borer`.
- Always pass `-q`, `-e bin.strings=false`, and `-e scr.color=0`** to prevent slow string scans and ANSI escape codes from polluting output.
- Always append `2>/dev/null`** to suppress Mach-O duplicate class warnings on `stderr`.
- Fallback for unanalyzed/large functions:** Replace `af; pdf` with `pd 80` to print a fixed instruction count without function boundary analysis.
- Calling convention (x86-64 macOS ABI): `rdi` = `self`, `rsi` = `_cmd` (selector pointer), `rdx` = 1st argument, `rcx` = 2nd argument, `rax` = return value.
