# TODO

- [x] Basic repo layout and docs
- [x] Verify APFS image extraction with apfs-fuse
- [x] Build lightweight C++23 dyld shared cache extractor
- [x] Extract AppKit standalone Mach-O and validate with llvm + borer
- [x] Add host sanity test for dsc_extract
- [x] Decode tagged Objective-C relative list-of-lists
- [x] Inventory extracted Objective-C classes, metaclasses and ivars
- [x] Decode Objective-C method lists across subcaches
- [x] Map Objective-C header-info image indices across subcaches
- [x] Decode Objective-C protocols and properties across subcaches
- [x] Decode Objective-C categories across subcaches
- [x] Resolve symbol-backed Swift-stub category target names
- [ ] Improve Swift-stub names when symbols are missing
- [x] Resolve unified inventory superclass names across cached images
- [x] Integrate Objective-C metadata into a unified inventory
- [ ] Validate remaining Objective-C metadata formats and coverage
- [ ] Extract dyld shared cache map/symbol metadata for AppKit
- [ ] Set up AppKit build/tests
