# Finder/Dock dynamic lookup audit

Run from the repository root (the output directory must be new):

```sh
# Staged reference inventory only:
AppKit/scripts/audit-desktop-lookups.sh \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage /tmp/opencode/desktop-audit

# Add repository implementation comparison when a built dylib is available:
AppKit/scripts/audit-desktop-lookups.sh \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage /tmp/opencode/desktop-audit \
  /path/to/repository/AppKit.framework/Versions/A/AppKit /path/to/repository/include
python3 -m unittest discover -s tests -p test_appkit_desktop_lookups.py
```

The audit requires `ipsw`, `rizin`, `python3`, and a SHA-256 utility. The
four-column `evidence.tsv` schema and the existing `import-candidate` and
`literal-candidate` records are unchanged. Additional `call-site-resolved`
records include a `resolved-name` and `AppKit-classification` in their detail
column; unresolved call sites remain explicit. Optional final arguments are
the repository AppKit dylib and include root, also accepted as
`APPKIT_REPOSITORY_DYLIB` and `APPKIT_INCLUDE_ROOT`. They create
`resolution-summary.txt` and `repository-appkit-provenance.tsv` without
changing evidence.tsv.

## Resolution and classification

The helper gets segments from each input's 64-bit Mach-O `LC_SEGMENT_64`
commands, bounds-checks each vmaddr-to-fileoff translation, and reads the
32-byte `{isa, flags, chars, length}` CFString/NSConstantString layout. It
decodes bounded UTF-8 literals and flagged UTF-16 literals. High pointer tag
bits are masked to the canonical low 48-bit x86-64 address before mapping.
Invalid layouts, pointers, lengths, or encodings are left unresolved. Rizin
`is` class records provide the staged AppKit export set; `@interface` names in
staged AppKit `Headers/*.h` provide the declaration set. Classification is
`exported`, `declared`, or `unknown` (exported takes precedence).

Repository resolution classifies matching `_OBJC_CLASS_$_...` exports as
`direct`, header-backed names lacking an export as `reexport` candidates, and
other names as `absent`. Header-backed is not proof of a Mach-O re-export.
Selector declarations are reported as direct declaration evidence. The summary
lists each distinct resolved name and missing class/selector names.

## Evidence from the staged artifacts

Exact artifact paths and SHA-256 values:

| Artifact | SHA-256 |
| --- | --- |
| `System/Library/CoreServices/Finder.app/Contents/MacOS/Finder` | `f8215672173427aa3054c9052cd30604e322084ac8c5ebd6ed94c5f0fbfa09c7` |
| `System/Library/CoreServices/Dock.app/Contents/MacOS/Dock` | `09ecadafd859eff7de7a2a6291db0937ed080f26865e703a8e40858a9a988ab5` |
| `System/Library/Frameworks/AppKit.framework/Versions/A/AppKit` | `03a194b16d1a81c1020bbc658507b91054dbb176098b26618e407a5b8c9c048f` |

Commands used to establish the format/address evidence:

```sh
rizin -q -e bin.strings=false -e scr.color=0 -c 'iS' \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder
rizin -q -e bin.strings=false -e scr.color=0 -c 'px 32 @ 0x1000ab730' \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder
ipsw --no-color macho a2o \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder \
  0x1000ab730
ipsw --no-color macho a2o \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage/System/Library/CoreServices/Finder.app/Contents/MacOS/Finder \
  0x10009962b
rizin -q -e bin.strings=false -e scr.color=0 -c 'is' \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage/System/Library/Frameworks/AppKit.framework/Versions/A/AppKit
```

For Finder's `NSClassFromString` call at `0x10000e143`, the nearby object
`0x1000ab730` maps to file offset `0xab730`; its chars pointer maps to
`0x9962b`, whose bytes are `NSImage`. This name is classified `exported`.
Across the generated audit there are 54 resolved Finder records (36 exported,
18 unknown) and 14 resolved Dock records (all unknown). Distinct names include
Finder `NSAppearance`, `NSImage`, `NSImageSymbolConfiguration`, `NSPopUpButton`,
`NSScrollView`, `NSSecureTextField`, `NSSharingServicePicker`, `NSWorkspace`,
and `NSWorkspaceOpenConfiguration` (exported); other resolved Finder/Dock names
are in `evidence.tsv`. The artifact hashes above match the run's provenance.

The exact staged inventory command run for this pass was:

```sh
AppKit/scripts/audit-desktop-lookups.sh \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage \
  /tmp/opencode/desktop-lookups-subagent
```

It produced 54 Finder and 14 Dock resolved records (68 total). Its staged
AppKit SHA-256 was
`03a194b16d1a81c1020bbc658507b91054dbb176098b26618e407a5b8c9c048f`;
Finder and Dock hashes were
`f8215672173427aa3054c9052cd30604e322084ac8c5ebd6ed94c5f0fbfa09c7` and
`09ecadafd859eff7de7a2a6291db0937ed080f26865e703a8e40858a9a988ab5`.

Running the same inventory against the repository binary
`AppKit/build/responder/AppKit.framework/Versions/C/AppKit`
(SHA-256 `d00df095cb50ca63895c83343bef94baf1524dad0c4a4521ddab85ce2df925e9`)
with `AppKit/include` produced `resolution-summary.txt`: the 25 distinct
resolved names classify as 11 direct, 0 header-only reexport candidates, and 14
absent (no missing class names; `_NSSolarium` is now a direct export). The 14
absent names belong to QuartzCore, CoreUI, IconServices, QuickLook,
UniformTypeIdentifiers, Finder's own `FCBrowser`, or a selector string; none
are AppKit-owned class exports. Rizin prints repository-built classes as
`class NSFoo`, so the resolver accepts both that form and `_OBJC_CLASS_$_NSFoo`
symbol lines.

## Limitations

`pd 8` identifies nearby CFString references, not proven argument dataflow;
one call can therefore report multiple nearby objects. A resolved record means
the object's backing literal was decoded, not that the literal was passed to
the API, used at runtime, or successfully resolved. Calls through wrappers,
indirect references, dynamically constructed strings, and cross-block register
dataflow are not recovered. Export classification is static symbol evidence;
header classification is declaration evidence, not runtime availability.
Candidate/import rows likewise do not prove execution or completeness.
