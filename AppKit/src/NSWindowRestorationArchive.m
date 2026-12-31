// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowRestorationArchive.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSCoder.h>

@implementation NSWindowRestorationArchive
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init
{
    return [self initWithRecords:@[]];
}
- (instancetype)initWithRecords:(NSArray *)newRecords
{
    self = [super init];
    if (self != nil)
        self->records = [newRecords copy] ?: @[];
    return self;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:records forKey:@"records"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    return [self initWithRecords:[coder decodeObjectForKey:@"records"]];
}
+ (void)archiveForWindows:(NSArray *)windows options:(NSWindowRestorationArchivingOptions *)options completionHandler:(void (^)(NSWindowRestorationArchive *))handler
{
    (void)options;
    if (handler != nil)
        handler([[self alloc] initWithRecords:windows]);
}
+ (void)restoreArchive:(NSWindowRestorationArchive *)archive options:(NSWindowRestorationOptions *)options completionHandler:(void (^)(NSArray *))handler
{
    (void)options;
    if (handler != nil)
        handler(archive->records ?: @[]);
}
@end
