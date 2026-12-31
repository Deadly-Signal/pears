// SPDX-License-Identifier: MIT
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <assert.h>

@interface NSFontManagerFixtureTarget : NSObject
@property (nonatomic) unsigned int calls;
- (void)changed:(id)sender;
@end

@implementation NSFontManagerFixtureTarget
- (void)changed:(id)sender
{
    assert(sender == [NSFontManager sharedFontManager]);
    self.calls++;
}
@end

int main(void)
{
    NSFontManager *manager = [NSFontManager sharedFontManager];
    assert(manager != nil);
    assert(manager == [NSFontManager sharedFontManager]);
    assert(manager.isEnabled);
    assert(!manager.isMultiple);
    assert(manager.selectedFont == nil);
    assert([manager.availableFonts isKindOfClass:[NSArray class]]);
    assert([manager.availableFontFamilies isKindOfClass:[NSArray class]]);
    assert(manager.availableFonts == manager.availableFonts);
    assert(manager.availableFontFamilies == manager.availableFontFamilies);
    assert([[manager availableMembersOfFontFamily:nil] count] == 0);
    NSArray *systemMembers = [manager availableMembersOfFontFamily:@"System"];
    assert([systemMembers isKindOfClass:[NSArray class]]);
    for (id member in systemMembers) {
        assert([member isKindOfClass:[NSString class]]);
    }
    NSFont *systemFont = [NSFont systemFontOfSize:12.0];
    assert([manager convertFont:systemFont toSize:18.0].pointSize == 18.0);
    assert([manager convertFont:nil toSize:18.0] == nil);
    assert([manager convertFont:nil toHaveTrait:1] == nil);
    assert([manager traitsOfFont:nil] == 0);
    assert([manager weightOfFont:nil] == 0);
    assert([manager weightOfFont:systemFont] >= 0);
    assert([manager weightOfFont:systemFont] <= 14);
    assert([manager fontWithFamily:nil traits:0 weight:0 size:12.0] == nil);
    assert([manager fontWithFamily:@"System" traits:0 weight:0 size:0.0] == nil);
    assert([manager fontWithFamily:@"System" traits:0 weight:0 size:12.0] == nil ||
           [manager fontWithFamily:@"System" traits:0 weight:0 size:12.0].pointSize == 12.0);

    id font = [[NSObject alloc] init];
    [manager setSelectedFont:font isMultiple:YES];
    assert(manager.selectedFont == font);
    assert(manager.currentFont == font);
    assert(manager.isMultiple);

    NSFontManagerFixtureTarget *target = [[NSFontManagerFixtureTarget alloc] init];
    manager.target = target;
    manager.action = @selector(changed:);
    assert([manager sendAction]);
    assert(target.calls == 1);
    manager.enabled = NO;
    assert(![manager sendAction]);
    assert(target.calls == 1);
    manager.enabled = YES;
    manager.action = NULL;
    assert(![manager sendAction]);
    return 0;
}
