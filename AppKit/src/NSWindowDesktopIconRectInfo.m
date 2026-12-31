// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowDesktopIconRectInfo.h>

@implementation _NSWindowDesktopIconRectInfo
- (NSRect)iconRect { return _iconRect; }
- (void)setIconRect:(NSRect)rect { _iconRect = rect; }
- (NSRect)labelRect { return _labelRect; }
- (void)setLabelRect:(NSRect)rect { _labelRect = rect; }
@end
