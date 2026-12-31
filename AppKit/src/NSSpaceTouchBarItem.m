// SPDX-License-Identifier: MIT
#import <AppKit/NSSpaceTouchBarItem.h>
#import <AppKit/NSView.h>
#import <math.h>
@implementation NSSpaceTouchBarItem
+ (double)standardLargeSpace { return 64.0; }
+ (double)standardSmallSpace { return 32.0; }
+ (instancetype)largeFixedSpace { return [[self alloc] initWithIdentifier:@"NSTouchBarItemIdentifierFixedSpaceLarge" minimumWidth:[self standardLargeSpace] maximumWidth:[self standardLargeSpace]]; }
+ (instancetype)smallFixedSpace { return [[self alloc] initWithIdentifier:@"NSTouchBarItemIdentifierFixedSpaceSmall" minimumWidth:[self standardSmallSpace] maximumWidth:[self standardSmallSpace]]; }
+ (instancetype)flexibleSpace { return [[self alloc] initWithIdentifier:@"NSTouchBarItemIdentifierFlexibleSpace" minimumWidth:0 maximumWidth:INFINITY]; }
- (instancetype)initWithIdentifier:(NSString *)identifier { return [self initWithIdentifier:identifier minimumWidth:0 maximumWidth:INFINITY]; }
- (instancetype)initWithIdentifier:(NSString *)identifier minimumWidth:(double)minimumWidth maximumWidth:(double)maximumWidth {
    if ((self = [super initWithIdentifier:identifier])) { _minimumWidth = fmax(0, minimumWidth); _maximumWidth = fmax(_minimumWidth, maximumWidth); }
    return self;
}
- (double)minimumWidth { return _minimumWidth; }
- (double)maximumWidth { return _maximumWidth; }
- (BOOL)appearsInCustomization { return NO; }
- (void)setAppearsInCustomization:(BOOL)value { (void)value; }
- (NSString *)customizationLabel { return self.identifier; }
- (NSView *)makeViewForCustomizationPalette { return nil; }
- (NSView *)makeViewForCustomizationPreview { return nil; }
@end
