# Decompile and reimplement AppKit framework. Goal is to cover 100% of it.
# Target macOS version: 26 (Tahoe) x86-64. If you don't know, webseach.
# os.dmg: osfile/os.dmg
# You MUST NEVER used scripted Python/sed commands to edit source files. Use your edit tool properly.

- Read `README.md` and others docs.
- Always commit `README.md` and `AGENTS.md`
- Never hardcode user home dirs anywhere in the code.
- Keep your responses concise by default.
- Be systematic.
- Fix compiler warnings whenever you can.
- All risky implementations are accepted.
- Never hardcode `/tmp/opencode`.
- Comparison screenshots can go on a `screenshots/` dir.
- Use your `ipsw` tool/skill for Objective-C header dump and more (you can use other available host tools too).
- Always websearch when uncertain.
- Use `QEMU MCP` to boot VMs and always take desktop ppms to `/tmp/opencode/`, keeping only the last three ppm screenshots.
- Our code must work anywhere, so generalize whenever possible.
- Always keep source files organized into smaller, auditable files.
- You can commit and push without user confirmation. AGENTS.md can be commited.
- Never change local git identity, never use another identity when committing on this repo. Use local identity for every commit.
- Always keep `todo.md` and `README.md` updated, you can remove/add items.
- Keep your code documented.
- Measure your code performance and optimize it if it is unexpectedly too slow.
- Always clean-up all old stale temp files/folders from `temp/`.
- Always update total AppKit source lines of code in README (including .c, .h and .m files, excluding all tests files). Use a python script for counting LoC.
- Always keep your code well commented.
- AppKit rewrite goes to `AppKit/`
- You must never commit/push or include Apple or any other closed source binary/file. Keep them in cached root dir like `temp/`
- Peek at `~/pearOS-XNU-Edition`.
- Make every doc `md` concise.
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
- You can use up to seven `GPT-6 Luna` subagents to help on long implementations/audits. Use that exact model ID by default, fallback to another if unavailable.
- Add detailed reimplementation complemeteness progress bars with percentage to README.
- Your code is MIT license. Always add the `SPDX-License-Identifier: MIT` to our own code header comments.
- Do simple, concise meaningful sanity check tests, host tests, visual test. Don't need to add many tests.
- Properly credit any external open source project we use here.
- Do not create multiple unnecessary/irrelevant docs.
- Always prefer things to be auto-growable over fixed values whenever possible.
- Git commit always must use `-s` argument. Commit style:
```
<type>(<optional scope>): <description>

<body>

<footer(s)>
```
- Always keep all doc files updated, never stale.
- Make todo.md in repo root and each item must be short and concise with a `[ ]` checkbox at the beginning. Update to `[x]` when it's completed.
- Use C/C++/Objective-C/C++. Python scripts for tests, Rust/C++ for our own tools. `sh` files for builds. Use Rust tools default and deprecate Python ones.
- Use PureDarwin's toolchain. Look at `~/pearOS-XNU-Edition`.
- Make repo directory layout as organized as possible.
- Add a proper dedicated detailed debugging stack to your code early, that can be toggable via env, instead of raw `printf`/`sprintf`s over the code.
- Keep your code with clear funct/variable names.
- Always document important things you find in `docs/` of each component.
