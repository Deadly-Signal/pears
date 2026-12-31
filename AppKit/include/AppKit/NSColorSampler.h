// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <AppKit/NSColor.h>

typedef void (^NSColorSamplerSelectionHandler)(NSColor *selectedColor);

@interface NSColorSampler : NSObject {
@private
    id _xpcConnection;
    id _completionHandlers;
}
- (void)showSamplerWithSelectionHandler:(NSColorSamplerSelectionHandler)handler;
- (void)stopSampling;
@end
