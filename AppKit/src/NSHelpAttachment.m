// SPDX-License-Identifier: MIT
#import <AppKit/NSHelpAttachment.h>

@implementation NSHelpAttachment
- (instancetype)initWithFileName:(NSString *)name markerName:(NSString *)marker
{
    self = [super init];
    if (self != nil) {
        fileName = [name copy];
        markerName = [marker copy];
    }
    return self;
}
- (NSString *)fileName { return fileName; }
- (NSString *)markerName { return markerName; }
@end
