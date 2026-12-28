# Decompile and reimplement AppKit framework 
# Target macOS version: 26 (Tahoe) x86-64. If you don't know, webseach.

- Never hardcode user home dirs anywhere in the code.
- Never hardcode `/tmp/opencode`
- Use your borer MCP/program for RE.
- Always websearch when uncertain.
- Always keep source files organized into smaller, auditable files.
- You can commit and push without user confirmation. AGENTS.md can be commited.
- Never change local git identity, never use another identity when committing on this repo. Use local identity for every commit.
- Always keep `todo.md` updated, you can remove/add items.
- Keep your code documented.
- Always keep your code well commented.
- AppKit rewrite goes to `AppKit/`
- You must never commit/push or include Apple or any other closed source binary/file. Keep them in cached root dir like `temp/`
- Peek at `~/pearOS-XNU-Edition`.
- Make every doc `md` concise.
- Always document the approach you are going to take.
- Add detailed reimplementation complemeteness progress bars to README.
- Your code is MIT license. Always add the `SPDX-License-Identifier: MIT` to our own code header comments.
- Make sanity check tests, host tests, visual test.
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
- Use C/C++/Objective-C/C++. Python scripts for tests and our own tools. `sh` files for builds.
- Use PureDarwin's toolchain. Look at `~/pearOS-XNU-Edition`.
- Make repo directory layout as organized as possible.
- Add a proper dedicated detailed debugging stack to your code early, that can be toggable via env, instead of raw `printf`/`sprintf`s over the code.
- Always document important things you find in `docs/` of each component.
