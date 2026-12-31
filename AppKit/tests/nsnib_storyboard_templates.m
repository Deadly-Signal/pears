// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <AppKit/NSStoryboard.h>
#import <objc/runtime.h>

static ptrdiff_t PearsIvarOffset(Class cls, const char *name)
{
    Ivar ivar = class_getInstanceVariable(cls, name);
    return ivar ? ivar_getOffset(ivar) : -1;
}

int main(void)
{
    if (PearsIvarOffset([NSIBObjectData class], "rootObject") != 8 ||
        PearsIvarOffset([NSIBObjectData class], "nextOid") != 0x48 ||
        PearsIvarOffset([NSIBUserDefinedRuntimeAttributesConnector class], "object") != 0x18 ||
        PearsIvarOffset([NSStoryboardSegueTemplate class],
                        "_destinationControllerCreationSelectorName") != 0x38 ||
        PearsIvarOffset([NSStoryboardShowSegueTemplate class],
                        "_uniqueControllerIdentifier") != 0x40)
        return 1;

    NSObject *object = [[NSObject alloc] init];
    NSNibExternalObjectEntry *entry = [NSNibExternalObjectEntry entryWithKey:@"owner"
                                                                    forObject:object];
    if (![entry.key isEqualToString:@"owner"] || entry.object != object ||
        entry.objectDescription.length == 0)
        return 2;
    return 0;
}
