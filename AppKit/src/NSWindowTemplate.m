// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowTemplate.h>
#import <Foundation/NSString.h>

@implementation NSWindowTemplate
- (instancetype)init
{
    self = [super init];
    if (self) {
        windowBacking = NSBackingStoreBuffered;
        minSize = NSMakeSize(0.0, 0.0);
        maxSize = NSMakeSize(100000.0, 100000.0);
    }
    return self;
}
- (NSString *)title { return windowTitle; }
- (void)setTitle:(NSString *)value { if (windowTitle != value) windowTitle = [value copy]; }
- (NSString *)subtitle { return _subtitle; }
- (void)setSubtitle:(NSString *)value { if (_subtitle != value) _subtitle = [value copy]; }
- (NSString *)className { return windowClass; }
- (void)setClassName:(NSString *)value { if (windowClass != value) windowClass = [value copy]; }
- (unsigned long long)styleMask { return (unsigned long long)windowStyleMask; }
- (void)setStyleMask:(unsigned long long)value { windowStyleMask = (int)value; }
- (NSRect)contentRect { return windowRect; }
- (void)setContentRect:(NSRect)rect { windowRect = rect; }
- (NSRect)screenRect { return screenRect; }
- (void)setScreenRect:(NSRect)rect { screenRect = rect; }
- (NSWindow *)window { return realObject; }
- (void)setWindow:(NSWindow *)window { realObject = window; }
- (NSString *)name { return userInterfaceIdentifier; }
- (void)setName:(NSString *)name
{
    if (userInterfaceIdentifier != name)
        userInterfaceIdentifier = [name copy];
}
- (Class)windowClassForNibInstantiate
{
    Class cls = windowClass ? NSClassFromString(windowClass) : Nil;
    return cls && [cls isSubclassOfClass:[NSWindow class]] ? cls : [NSWindow class];
}
- (id)nibInstantiate
{
    if (realObject) return realObject;
    Class cls = [self windowClassForNibInstantiate];
    realObject = [[cls alloc] initWithContentRect:windowRect
                                       styleMask:(NSWindowStyleMask)windowStyleMask
                                         backing:(NSBackingStoreType)windowBacking
                                           defer:YES];
    if (realObject && windowTitle) [realObject setTitle:windowTitle];
    return realObject;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeRect:windowRect forKey:@"NSWindowRect"];
    [coder encodeInt64:windowStyleMask forKey:@"NSWindowStyleMask"];
    [coder encodeInt64:(int64_t)windowBacking forKey:@"NSWindowBacking"];
    [coder encodeObject:windowTitle forKey:@"NSWindowTitle"];
    [coder encodeObject:windowClass forKey:@"NSWindowClass"];
    [coder encodeObject:frameAutosaveName forKey:@"NSWindowFrameAutosaveName"];
    [coder encodeObject:userInterfaceIdentifier forKey:@"NSUserInterfaceItemIdentifier"];
    [coder encodeObject:_subtitle forKey:@"NSWindowSubtitle"];
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self) {
        windowRect = [coder decodeRectForKey:@"NSWindowRect"];
        windowStyleMask = (int)[coder decodeInt64ForKey:@"NSWindowStyleMask"];
        windowBacking = (unsigned long long)[coder decodeInt64ForKey:@"NSWindowBacking"];
        windowTitle = [[coder decodeObjectForKey:@"NSWindowTitle"] copy];
        windowClass = [[coder decodeObjectForKey:@"NSWindowClass"] copy];
        frameAutosaveName = [[coder decodeObjectForKey:@"NSWindowFrameAutosaveName"] copy];
        userInterfaceIdentifier = [[coder decodeObjectForKey:@"NSUserInterfaceItemIdentifier"] copy];
        _subtitle = [[coder decodeObjectForKey:@"NSWindowSubtitle"] copy];
    }
    return self;
}
@end
