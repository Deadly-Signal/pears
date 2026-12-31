// SPDX-License-Identifier: MIT
#import <AppKit/NSPageLayout.h>
#import <AppKit/NSPrintInfo.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSNumber.h>
#import <assert.h>

@interface PageLayoutCopyableInfo : NSObject <NSCopying>
@end

@interface PageLayoutForwardingInfo : NSObject <NSCopying>
{
    NSUInteger *_readCount;
    NSUInteger *_writeCount;
}
- (instancetype)initWithReadCount:(NSUInteger *)readCount writeCount:(NSUInteger *)writeCount;
- (void)readPrintInfo;
- (void)writePrintInfo;
@end

@interface PageLayoutDictionaryInfo : NSObject <NSCopying>
{
    NSDictionary *_values;
}
- (instancetype)initWithValues:(NSDictionary *)values;
- (NSDictionary *)dictionary;
- (void)setDictionary:(NSDictionary *)values;
@end

@implementation PageLayoutDictionaryInfo
- (instancetype)initWithValues:(NSDictionary *)values
{
    self = [super init];
    if (self != nil)
        _values = [values copy];
    return self;
}
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[PageLayoutDictionaryInfo alloc] initWithValues:_values];
}
- (NSDictionary *)dictionary { return _values; }
- (void)setDictionary:(NSDictionary *)values { _values = [values copy]; }
@end

@implementation PageLayoutCopyableInfo
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[PageLayoutCopyableInfo alloc] init];
}
@end

@implementation PageLayoutForwardingInfo
- (instancetype)initWithReadCount:(NSUInteger *)readCount writeCount:(NSUInteger *)writeCount
{
    self = [super init];
    if (self != nil) {
        _readCount = readCount;
        _writeCount = writeCount;
    }
    return self;
}
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    return [[PageLayoutForwardingInfo alloc] initWithReadCount:_readCount writeCount:_writeCount];
}
- (void)readPrintInfo
{
    if (_readCount != NULL)
        ++*_readCount;
}
- (void)writePrintInfo
{
    if (_writeCount != NULL)
        ++*_writeCount;
}
@end

int main(void)
{
    NSPageLayout *layout = [NSPageLayout pageLayout];
    assert(layout != nil);
    assert(layout == [NSPageLayout pageLayout]);
    assert(layout.accessoryControllers.count == 0);
    assert([layout runModal] == 0);

    float oldFactor = 0.0f;
    float newFactor = 0.0f;
    [layout convertOldFactor:&oldFactor newFactor:&newFactor];
    assert(oldFactor == 1.0f);
    assert(newFactor == 1.0f);
    [layout convertOldFactor:NULL newFactor:&newFactor];
    assert(newFactor == 1.0f);
    [layout convertOldFactor:&oldFactor newFactor:NULL];
    assert(oldFactor == 1.0f);
    [layout convertOldFactor:NULL newFactor:NULL];

    NSObject *printInfo = [[NSObject alloc] init];
    assert([layout runModalUsingPrintInfo:(id)printInfo] == 0);
    assert(layout.printInfo == (id)printInfo);
    assert([layout runModalWithPrintInfo:(id)printInfo] == 0);
    assert(layout.printInfo == (id)printInfo);

    NSPrintInfo *paperInfo = [[NSPrintInfo alloc] init];
    paperInfo.paperName = @"A4";
    paperInfo.orientation = NSLandscapeOrientation;
    [layout runModalUsingPrintInfo:paperInfo];
    assert(layout.printInfo != paperInfo);
    assert([layout.printInfo.paperName isEqualToString:@"A4"]);
    assert(layout.printInfo.orientation == NSLandscapeOrientation);
    layout.printInfo.paperName = @"Legal";
    [layout writePrintInfo];
    assert([paperInfo.paperName isEqualToString:@"Legal"]);

    [layout setAccessoryView:printInfo];
    assert([layout accessoryView] == printInfo);
    [layout setAccessoryView:nil];
    assert([layout accessoryView] == nil);

    NSObject *controller = [[NSObject alloc] init];
    [layout addAccessoryController:controller];
    [layout addAccessoryController:controller];
    assert(layout.accessoryControllers.count == 1);
    NSArray *controllerSnapshot = layout.accessoryControllers;
    NSObject *secondController = [[NSObject alloc] init];
    [layout addAccessoryController:secondController];
    assert(controllerSnapshot.count == 1);
    assert(layout.accessoryControllers.count == 2);
    assert(layout.accessoryControllers[0] == controller);
    assert(layout.accessoryControllers[1] == secondController);
    [layout removeAccessoryController:controller];
    assert(controllerSnapshot.count == 1);
    assert(layout.accessoryControllers.count == 1);
    assert(layout.accessoryControllers[0] == secondController);
    [layout removeAccessoryController:secondController];
    assert(layout.accessoryControllers.count == 0);
    [layout removeAccessoryController:controller];

    PageLayoutCopyableInfo *copyableInfo = [[PageLayoutCopyableInfo alloc] init];
    [layout runModalUsingPrintInfo:(id)copyableInfo];
    id presentedInfo = layout.printInfo;
    assert(presentedInfo != (id)copyableInfo);
    assert([presentedInfo isKindOfClass:[PageLayoutCopyableInfo class]]);
    [layout writePrintInfo];
    assert(layout.printInfo != presentedInfo);
    assert([(id)layout.printInfo isKindOfClass:[PageLayoutCopyableInfo class]]);

    PageLayoutDictionaryInfo *dictionaryOriginal =
        [[PageLayoutDictionaryInfo alloc] initWithValues:@{ @"value": @1 }];
    [layout runModalUsingPrintInfo:(id)dictionaryOriginal];
    id dictionaryPresented = layout.printInfo;
    assert(dictionaryPresented != (id)dictionaryOriginal);
    [(PageLayoutDictionaryInfo *)dictionaryPresented setDictionary:@{ @"value": @2 }];
    [layout writePrintInfo];
    assert(layout.printInfo == (id)dictionaryPresented);
    assert([[(PageLayoutDictionaryInfo *)dictionaryOriginal dictionary][@"value"] intValue] == 2);

    [layout readPrintInfo];
    assert(layout.printInfo != nil);
    assert(layout.printInfo != (id)copyableInfo);

    NSUInteger readCount = 0;
    NSUInteger writeCount = 0;
    PageLayoutForwardingInfo *forwardingInfo =
        [[PageLayoutForwardingInfo alloc] initWithReadCount:&readCount writeCount:&writeCount];
    [layout runModalUsingPrintInfo:(id)forwardingInfo];
    assert(readCount == 1);
    [layout writePrintInfo];
    assert(writeCount == 1);
    assert(layout.printInfo != (id)forwardingInfo);

    id panelInfo = layout.printInfo;
    [layout setAccessoryView:controller];
    [layout _clearPerPanelIvars];
    assert(layout.printInfo == nil);
    assert([layout accessoryView] == nil);
    assert(layout.accessoryControllers.count == 1);
    assert(panelInfo != nil);
    return 0;
}
