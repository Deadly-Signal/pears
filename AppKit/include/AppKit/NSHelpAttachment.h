// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSTokenAttachment.h>

@interface NSHelpAttachment : NSTextAttachment {
@protected
    NSString *markerName;
    NSString *fileName;
}
- (instancetype)initWithFileName:(NSString *)name markerName:(NSString *)marker;
- (NSString *)fileName;
- (NSString *)markerName;
@end
