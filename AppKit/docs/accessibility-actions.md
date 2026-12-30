# Accessibility element action fallback

`NSAccessibilityElement` now declares the eleven Tahoe
`accessibilityPerform*` selectors and returns `NO` for each. It adds no ivars,
so the class keeps its measured eight-byte instance extent. A private action
runtime is not available in this framework yet; these methods do not claim to
activate controls or dispatch VoiceOver actions.

Static reference: `temp/dyld-local/dyld_shared_cache_x86_64h`, SHA-256
`9683fb41ee1890a0b57abe1d3c15ed1fd54a983e13f7d48f5031457e6906b8b3`, with
`temp/extracted/AppKit`, SHA-256
`398ca14c0d75f8f67709cc60a6d0a8d5ffe606e7d43bce6d453e334bbda3646`. `ipsw
class-dump` reports all eleven selectors as returning signed char. Rizin
inspection of Tahoe cancel (`0x7ff807a7f3b1`), press
(`0x7ff807a7f46b`), and show-menu (`0x7ff807a7f4e7`) shows each sending a
private action message and then returning false. The private receiver's side
effects are not inferred here. The fixture checks the local false fallback for
all eleven methods; it has not been executed in a guest.
