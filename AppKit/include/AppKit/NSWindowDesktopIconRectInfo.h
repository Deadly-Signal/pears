// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSView.h>
#import <Foundation/NSObject.h>

@interface _NSWindowDesktopIconRectInfo : NSObject {
@private
    NSRect _iconRect;
    NSRect _labelRect;
}
@property NSRect iconRect;
@property NSRect labelRect;
@end
