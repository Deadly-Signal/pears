// SPDX-License-Identifier: MIT
#import <AppKit/NSRuleEditor.h>

@implementation NSRuleEditorButtonCell
- (void)setRuleEditorButtonType:(NSInteger)type { [self setTag:type]; }
- (NSSize)cellSizeForBounds:(NSRect)bounds { return [super cellSizeForBounds:bounds]; }
- (signed char)_acceptsFirstMouseForEvent:(id)event inView:(id)view { (void)event; (void)view; return 1; }
@end
