// SPDX-License-Identifier: MIT
#import <AppKit/NSSecureTextView.h>
#import <objc/runtime.h>

@implementation NSSecureTextView
+ (instancetype)secureTextViewForWindow:(id)window
{
    (void)window;
    return [[self alloc] initWithFrame:NSZeroRect];
}
- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self) {
        _sdvFlags._secureInput = 1;
        [super setRichText:NO];
        [super setSelectable:YES];
    }
    return self;
}
- (void)enableSecureInput:(BOOL)enabled
{
    _sdvFlags._secureInput = enabled ? 1U : 0U;
    // TODO: Start/end the OS secure-input session once its ABI is available;
    // the local secure-input flag remains enforced independently.
}
- (void)setRichText:(BOOL)richText { (void)richText; [super setRichText:NO]; }
- (void)setSelectable:(BOOL)selectable { [super setSelectable:selectable]; }
- (void)setImportsGraphics:(BOOL)importsGraphics
{
    // Secure text views never accept graphics, regardless of the caller's request.
    [super setImportsGraphics:NO];
    (void)importsGraphics;
}
- (void)copy:(id)sender { (void)sender; }
- (NSArray *)writablePasteboardTypes { return @[]; }
- (BOOL)writeSelectionToPasteboard:(id)pasteboard type:(id)type
{
    (void)pasteboard; (void)type;
    return NO;
}
@end
