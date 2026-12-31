// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSKeyedUnarchiver.h>
#import <Foundation/NSString.h>
#import <objc/runtime.h>
#include <assert.h>

@interface NibFixtureObject : NSObject
@property (nonatomic, strong) id outlet;
@property (nonatomic, strong) id target;
@property (nonatomic) SEL action;
@end
@implementation NibFixtureObject
- (void)setTarget:(id)value { _target = value; }
- (void)setAction:(SEL)value { _action = value; }
- (void)fire:(id)sender { (void)sender; }
@end

int main(void)
{
    assert([[NSNib alloc] initWithContentsOfURL:nil] == nil);
    NSNib *nib = [[NSNib alloc] initWithNibData:[NSData data] bundle:nil];
    assert(nib == nil);

    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:@"nib-data"];
    assert(data != nil);
    NSNib *source = [[NSNib alloc] initWithNibData:data bundle:nil];
    NSData *encoded = [NSKeyedArchiver archivedDataWithRootObject:source];
    NSNib *decoded = [NSKeyedUnarchiver unarchiveObjectWithData:encoded];
    assert([decoded isKindOfClass:[NSNib class]]);

    NSObject *coder = [[NSObject alloc] init];
    NSNibExternalObjectEntry *entry = [NSNibExternalObjectEntry entryWithKey:@"owner" forObject:source];
    [NSNibExternalObjectPlaceholder addMappingFromIdentifier:@"owner" toEntry:entry forCoder:coder];
    assert([NSNibExternalObjectPlaceholder mappedEntryForCoder:coder withIdentifier:@"owner"] == entry);
    [NSNibExternalObjectPlaceholder removeMappingForCoder:coder withIdentifier:@"owner"];
    assert([NSNibExternalObjectPlaceholder mappedEntryForCoder:coder withIdentifier:@"owner"] == nil);
    [NSNibExternalObjectPlaceholder removeMappingsForCoder:coder];
    assert([entry object] == source);

    NibFixtureObject *from = [[NibFixtureObject alloc] init];
    NibFixtureObject *to = [[NibFixtureObject alloc] init];
    NSNibOutletConnector *outlet = [[NSNibOutletConnector alloc] init];
    outlet.source = from; outlet.destination = to; outlet.label = @"outlet";
    [outlet establishConnection];
    assert(from.outlet == to);
    [outlet teardownConnection];
    assert(from.outlet == nil);
    NSNibControlConnector *control = [[NSNibControlConnector alloc] init];
    control.source = from; control.destination = to; control.label = @"fire:";
    [control establishConnection];
    assert(from.target == to && from.action == @selector(fire:));
    [control teardownConnection];
    assert(from.target == nil && from.action == NULL);

    assert([[NSNib _NSNibRegisterNIBPath:@"/fixture/Test.nib"] isEqual:@"/fixture/Test.nib"]);
    assert([NSNib _NSNibPathForNibID:@"1"] == nil); // Registry contains paths only until an ID is registered.
    Ivar dataIvar = class_getInstanceVariable([NSNib class], "_data");
    Ivar decoderIvar = class_getInstanceVariable([NSNib class], "_reusableDecoder");
    Ivar flagsIvar = class_getInstanceVariable([NSNib class], "_flags");
    assert(dataIvar && ivar_getOffset(dataIvar) == 0x8);
    assert(flagsIvar && ivar_getOffset(flagsIvar) == 0x28);
    assert(decoderIvar && ivar_getOffset(decoderIvar) == 0x38);
    assert(class_getInstanceSize([NSNib class]) >= 0x40);

    NSData *malformed = [@"not an archive" dataUsingEncoding:4];
    NSNib *broken = [[NSNib alloc] initWithNibData:malformed bundle:nil];
    NSArray *objects = nil;
    assert(![broken instantiateWithOwner:nil topLevelObjects:&objects]);
    assert(objects == nil);
    return 0;
}
