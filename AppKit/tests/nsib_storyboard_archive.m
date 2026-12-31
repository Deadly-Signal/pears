// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <AppKit/NSClassSwapper.h>
#import <AppKit/NSCustomObject.h>
#import <AppKit/NSStoryboard.h>
#import <Foundation/NSData.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSKeyedUnarchiver.h>
#import <Foundation/NSMapTable.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#include <assert.h>
#include <stdint.h>

@interface NSIBObjectData (StoryboardArchiveFixture)
- (id)objectTable;
- (id)nameTable;
- (id)oidTable;
- (id)classTable;
- (BOOL)shouldEncodeDesigntimeData;
@end
@interface NSClassSwapper (StoryboardArchiveFixture)
- (id)nibInstantiate;
@end

static ptrdiff_t PearsStoryboardIvarOffset(Class cls, const char *name)
{
    Ivar ivar = class_getInstanceVariable(cls, name);
    return ivar == NULL ? -1 : ivar_getOffset(ivar);
}

int main(void)
{
    NSIBObjectData *data = [[NSIBObjectData alloc] init];
    assert(data != nil && [data objectTable] != nil && [data nameTable] != nil);
    assert([data oidTable] != nil && [data classTable] != nil);
    assert([data nextObjectID] == 0 && ![data shouldEncodeDesigntimeData]);
    [data setRootObject:@"root"];
    [data setNextObjectID:9];
    [[data nameTable] setObject:@"root" forKey:@"rootName"];
    NSData *archive = [NSKeyedArchiver archivedDataWithRootObject:data];
    NSIBObjectData *decoded = [NSKeyedUnarchiver unarchiveObjectWithData:archive];
    assert([[decoded rootObject] isEqual:@"root"]);
    assert([decoded nextObjectID] == 9);
    assert([[[decoded nameTable] objectForKey:@"rootName"] isEqual:@"root"]);
    assert(PearsStoryboardIvarOffset([NSIBObjectData class], "rootObject") == 8);
    assert(PearsStoryboardIvarOffset([NSIBObjectData class], "nextOid") == 0x48);
    assert(PearsStoryboardIvarOffset([NSIBObjectData class], "targetFramework") == 0x60);

    NSCustomObject *custom = [[NSCustomObject alloc] init];
    [custom setClassName:NSStringFromClass([NSObject class])];
    NSCustomObject *customDecoded = [NSKeyedUnarchiver unarchiveObjectWithData:
        [NSKeyedArchiver archivedDataWithRootObject:custom]];
    assert([[customDecoded className] isEqual:NSStringFromClass([NSObject class])]);
    assert([[customDecoded nibInstantiate] isKindOfClass:[NSObject class]]);

    NSClassSwapper *swapper = [[NSClassSwapper alloc] init];
    [swapper setClassName:NSStringFromClass([NSObject class])];
    [swapper setTemplate:[[NSObject alloc] init]];
    NSClassSwapper *swapperDecoded = [NSKeyedUnarchiver unarchiveObjectWithData:
        [NSKeyedArchiver archivedDataWithRootObject:swapper]];
    assert([[swapperDecoded nibInstantiate] isKindOfClass:[NSObject class]]);

    NSStoryboard *invalid = [[NSStoryboard alloc] initWithName:@"" bundle:nil];
    assert(invalid == nil);
    NSStoryboardShowSegueTemplate *template = [[NSStoryboardShowSegueTemplate alloc] init];
    assert([template effectiveSegueClass] == [NSStoryboardSegue class]);
    assert([template targetController] == nil);
    NSStoryboardSegue *segue = [NSStoryboardSegue segueWithIdentifier:@"go"
        source:nil destination:nil performHandler:nil];
    assert([[segue identifier] isEqual:@"go"]);
    [template perform:nil];

    assert(PearsStoryboardIvarOffset([NSStoryboard class], "_bundle") == 8);
    assert(PearsStoryboardIvarOffset([NSStoryboardSegueTemplate class], "_identifier") == 8);
    assert(PearsStoryboardIvarOffset([NSStoryboardShowSegueTemplate class],
                                     "_uniqueControllerIdentifier") == 0x40);
    assert(PearsStoryboardIvarOffset([NSStoryboardPopoverSegueTemplate class],
                                     "_hasFullSizeContent") >= 0x58);
    return 0;
}
