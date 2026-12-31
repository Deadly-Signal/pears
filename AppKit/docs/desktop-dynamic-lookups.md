# Finder/Dock dynamic lookup audit

Run from the repository root:

```sh
AppKit/scripts/audit-desktop-lookups.sh \
  /home/creitin/pearOS-XNU-Edition/build/darwin/stage /tmp/opencode/desktop-audit
python3 -m unittest discover -s tests -p test_appkit_desktop_lookups.py
```

The output directory must not already exist. The audit requires `ipsw`, `rizin`,
`python3`, and a SHA-256 utility. `evidence.tsv` keeps the original four-column
header and the original `import-candidate` / `literal-candidate` rows, then adds
`call-site-unresolved` rows. The helper uses Rizin `aaa`, `axt` against lookup
imports, and `pd 8` around each direct call to identify nearby CFString object
references. Those references are not treated as decoded string arguments:
classifying a name from the object address alone would be unsound. Call-site
rows therefore explicitly say `AppKit-classification=unknown`. The audit does
not currently prove names, classify AppKit declarations, or follow indirect
helper thunks.

## Exact artifacts and findings

Artifacts inspected in the stage used for this run:

| Artifact | SHA-256 |
| --- | --- |
| `System/Library/CoreServices/Finder.app/Contents/MacOS/Finder` | `f8215672173427aa3054c9052cd30604e322084ac8c5ebd6ed94c5f0fbfa09c7` |
| `System/Library/CoreServices/Dock.app/Contents/MacOS/Dock` | `09ecadafd859eff7de7a2a6291db0937ed080f26865e703a8e40858a9a988ab5` |
| `System/Library/Frameworks/AppKit.framework/Versions/C/AppKit` | `03a194b16d1a81c1020bbc658507b91054dbb176098b26618e407a5b8c9c048f` |

Finder has direct `NSClassFromString` call sites; nearby disassembly at some
sites identifies CFString object addresses (for example `0x1000ab730` at
`0x10000e143`) but does not yet decode their backing class-name literal.
Therefore no Finder class/selector names are reported as resolved. The Dock
and Finder exact call-site rows, including unresolved cases, are in generated
`evidence.tsv`; use that file rather than inferring names from unrelated string
occurrences. The AppKit hash is recorded for reference only: this pass does not
compare candidate names against its Objective-C metadata or exports.

Limitations: only direct import xrefs are considered; indirect calls, wrappers,
dataflow across basic blocks, dynamic construction, and argument values passed
through registers from earlier code are not recovered. A nearby CFString
reference is evidence of an object operand, not proof it is the lookup's
argument. Imports, string matches, and call-site candidates do not establish
runtime execution, successful resolution, receiver behavior, or completeness.
