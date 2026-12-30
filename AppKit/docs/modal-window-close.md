<!-- SPDX-License-Identifier: MIT -->
# Modal window close handling

When an active modal window closes, `NSApplication` marks its session aborted
and wakes event waiters. The session remains on the stack until its owner calls
`endModalSession:`; that path restores the prior visible key window. The event
fixture covers close, aborted response, and key restoration.

Static comparison used Tahoe 25G229 x86-64h cache
`temp/dyld-local/dyld_shared_cache_x86_64h` (SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`) and its
extracted `temp/extracted/AppKit` (SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`).
`ipsw class-dump` identifies `runModalSession:` at `0x7ff80763d933` and
`endModalSession:` at `0x7ff80709c80b`. Rizin shows the first uses Tahoe's
modal run-loop bridge and the second dispatches session cleanup. These facts
establish API and session evidence; they do not establish Tahoe's exact close
response. The repository close-to-abort policy and fixture are unbuilt in the
incomplete SDK stage and have not been guest-tested.
