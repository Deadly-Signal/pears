// SPDX-License-Identifier: MIT
// Sanity checks for NSText's text and selection state, not text rendering.
#import <AppKit/NSText.h>
#import <Foundation/NSAttributedString.h>

@interface NSTextFixtureDelegate : NSObject <NSTextDelegate>
@property (nonatomic) BOOL allowsChange;
@property (nonatomic) NSUInteger callbackCount;
@property (nonatomic) NSUInteger changeNotificationCount;
@property (nonatomic) NSRange lastRange;
@property (nonatomic, copy) NSString *lastReplacement;
@end

@implementation NSTextFixtureDelegate
- (BOOL)textView:(NSText *)textView shouldChangeTextInRange:(NSRange)range
replacementString:(NSString *)replacement
{
    (void)textView;
    self.callbackCount++;
    self.lastRange = range;
    self.lastReplacement = replacement;
    return self.allowsChange;
}
- (void)textDidChange:(NSNotification *)notification
{
    (void)notification;
    self.changeNotificationCount++;
}
@end

int main(void)
{
    NSText *text = [[NSText alloc] initWithFrame:NSMakeRect(0.0, 0.0, 200.0, 40.0)];
    if (text.isRulerVisible)
        return 29;
    [text toggleRuler:nil];
    if (!text.isRulerVisible)
        return 30;
    [text toggleRuler:text];
    if (text.isRulerVisible)
        return 31;
    text.string = @"hello";
    NSAttributedString *styled =
        [[NSAttributedString alloc] initWithString:@"hello"];
    text.attributedString = styled;
    if (![text.attributedString.string isEqualToString:@"hello"])
        return 5;
    NSObject *fontMarker = [[NSObject alloc] init];
    NSObject *colorMarker = [[NSObject alloc] init];
    NSRange effectiveRange = NSMakeRange(0, 0);
    [text setFont:(NSFont *)fontMarker range:NSMakeRange(1, 2)];
    [text setTextColor:(NSColor *)colorMarker range:NSMakeRange(2, 2)];
    if ([text.attributedString attribute:@"NSFont" atIndex:1
                          effectiveRange:&effectiveRange] != fontMarker ||
        [text.attributedString attribute:@"NSColor" atIndex:2
                          effectiveRange:&effectiveRange] != colorMarker)
        return 23;
    [text setFont:nil range:NSMakeRange(1, 2)];
    [text setTextColor:nil range:NSMakeRange(2, 2)];
    if ([text.attributedString attribute:@"NSFont" atIndex:1
                          effectiveRange:&effectiveRange] != nil ||
        [text.attributedString attribute:@"NSColor" atIndex:2
                          effectiveRange:&effectiveRange] != nil)
        return 24;
    [text setTextColor:(NSColor *)colorMarker range:NSMakeRange(99, 1)];
    if ([text.attributedString attribute:@"NSColor" atIndex:2
                          effectiveRange:&effectiveRange] != nil)
        return 25;
    text.alignment = 0;
    [text alignCenter:nil];
    if (text.alignment != 2)
        return 6;
    text.alignment = 99;
    text.baseWritingDirection = 99;
    if (text.alignment != 2 || text.baseWritingDirection != 0)
        return 15;
    text.baseWritingDirection = 2;
    if (text.baseWritingDirection != 2)
        return 16;
    text.maxSize = NSMakeSize(-1.0, 120.0);
    if (!NSEqualSizes(text.maxSize, NSMakeSize(0.0, 120.0)))
        return 18;
    text.minSize = NSMakeSize(40.0, 60.0);
    text.maxSize = NSMakeSize(30.0, 50.0);
    if (!NSEqualSizes(text.minSize, NSMakeSize(30.0, 50.0)) ||
        !NSEqualSizes(text.maxSize, NSMakeSize(30.0, 50.0)))
        return 19;
    text.minSize = NSMakeSize(80.0, 90.0);
    if (!NSEqualSizes(text.minSize, NSMakeSize(30.0, 50.0)))
        return 20;
    text.horizontallyResizable = YES;
    text.verticallyResizable = YES;
    if (!text.isHorizontallyResizable || !text.isVerticallyResizable)
        return 21;
    text.horizontallyResizable = YES;
    text.verticallyResizable = NO;
    if (!text.isHorizontallyResizable || text.isVerticallyResizable)
        return 22;
    text.selectedRange = NSMakeRange(1, 3);
    text.editable = YES;
    if (![text.string isEqualToString:@"hello"] ||
        !NSEqualRanges(text.selectedRange, NSMakeRange(1, 3)) ||
        !text.isEditable || !text.isSelectable || !text.isRichText)
        return 1;
    [text selectAll:nil];
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(0, 5)))
        return 7;
    text.selectable = NO;
    text.selectedRange = NSMakeRange(2, 1);
    [text selectAll:nil];
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(0, 0)))
        return 8;
    text.selectable = NO;
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(0, 0)))
        return 26;
    text.selectable = YES;
    text.selectedRange = NSMakeRange(NSUIntegerMax, NSUIntegerMax);
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(5, 0)))
        return 32;
    text.selectedRange = NSMakeRange(2, NSUIntegerMax);
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(2, 3)))
        return 33;
    text.editable = NO;
    text.editable = NO;
    if (text.isEditable)
        return 28;
    text.editable = YES;
    [text replaceCharactersInRange:NSMakeRange(1, 3) withString:@"i"];
    if (![text.string isEqualToString:@"hio"] ||
        ![text.attributedString.string isEqualToString:@"hio"] ||
        !NSEqualRanges(text.selectedRange, NSMakeRange(2, 0)))
        return 2;
    text.selectedRange = NSMakeRange(99, 5);
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(3, 0)))
        return 3;
    text.selectedRange = NSMakeRange(2, 99);
    if (!NSEqualRanges(text.selectedRange, NSMakeRange(2, 1)))
        return 17;
    text.selectedRange = NSMakeRange(1, 2);
    [text delete:nil];
    if (![text.string isEqualToString:@"h"] ||
        !NSEqualRanges(text.selectedRange, NSMakeRange(1, 0)))
        return 4;

    [text scrollRangeToVisible:NSMakeRange(0, 8)];
    [text scrollRangeToVisible:NSMakeRange(50, 1)];

    NSTextFixtureDelegate *delegate = [[NSTextFixtureDelegate alloc] init];
    text.delegate = delegate;
    delegate.allowsChange = NO;
    [text insertText:@"blocked"];
    if (![text.string isEqualToString:@"h"] || delegate.callbackCount != 1 ||
        delegate.changeNotificationCount != 0 ||
        !NSEqualRanges(delegate.lastRange, NSMakeRange(1, 0)) ||
        ![delegate.lastReplacement isEqualToString:@"blocked"])
        return 9;
    delegate.allowsChange = YES;
    [text insertText:@"i"];
    if (![text.string isEqualToString:@"hi"] ||
        delegate.changeNotificationCount != 1 ||
        !NSEqualRanges(text.selectedRange, NSMakeRange(2, 0)))
        return 10;
    text.editable = NO;
    [text insertText:@"ignored"];
    if (![text.string isEqualToString:@"hi"])
        return 11;

    text.editable = YES;
    text.richText = NO;
    NSAttributedString *plain = text.attributedString;
    if (![plain.string isEqualToString:@"hi"])
        return 12;
    text.string = @"plain";
    if (text.attributedString.length != 5 ||
        ![text.attributedString.string isEqualToString:@"plain"])
        return 13;

    NSUInteger notificationsBeforeInvalidRange = delegate.callbackCount;
    [text replaceCharactersInRange:NSMakeRange(4, 3) withString:@"x"];
    if (![text.string isEqualToString:@"plain"] ||
        delegate.callbackCount != notificationsBeforeInvalidRange ||
        delegate.changeNotificationCount != 1)
        return 14;
    [text replaceCharactersInRange:NSMakeRange(0, 1)
                        withString:(NSString *)(id)[[NSObject alloc] init]];
    return [text.string isEqualToString:@"plain"] &&
        delegate.callbackCount == notificationsBeforeInvalidRange &&
        delegate.changeNotificationCount == 1 ? 0 : 27;
}
