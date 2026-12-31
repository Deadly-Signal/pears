// SPDX-License-Identifier: MIT
#import <AppKit/NSTabBarItem.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSCoder.h>

@implementation NSTabBarItem

+ (BOOL)supportsSecureCoding { return YES; }

- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _label = [@"" copy];
        _showIcon = YES;
    }
    return self;
}

- (NSString *)label { return _label; }
- (void)setLabel:(NSString *)value
{
    _label = [value copy];
}
- (NSAttributedString *)attributedTitle { return _attributedTitle; }
- (void)setAttributedTitle:(NSAttributedString *)value
{
    _attributedTitle = [value copy];
}
- (NSString *)toolTip { return _toolTip; }
- (void)setToolTip:(NSString *)value
{
    _toolTip = [value copy];
}
- (NSArray *)accessoryViews { return _accessoryViews; }
- (void)setAccessoryViews:(NSArray *)value
{
    _accessoryViews = [value copy];
}
- (NSImage *)image { return _image; }
- (void)setImage:(NSImage *)value
{
    _image = value;
}
- (NSColor *)themeColor { return _themeColor; }
- (void)setThemeColor:(NSColor *)value
{
    _themeColor = [value copy];
}
- (signed char)isPinned { return _pinned; }
- (void)setPinned:(signed char)value { _pinned = value != 0; }
- (signed char)showIcon { return _showIcon; }
- (void)setShowIcon:(signed char)value { _showIcon = value != 0; }
- (signed char)hideTab { return _hideTab; }
- (void)setHideTab:(signed char)value { _hideTab = value != 0; }

- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_label forKey:@"label"];
    [coder encodeObject:_attributedTitle forKey:@"attributedTitle"];
    [coder encodeObject:_toolTip forKey:@"toolTip"];
    [coder encodeObject:_accessoryViews forKey:@"accessoryViews"];
    [coder encodeObject:_image forKey:@"image"];
    [coder encodeObject:_themeColor forKey:@"themeColor"];
    [coder encodeBool:_pinned forKey:@"pinned"];
    [coder encodeBool:_showIcon forKey:@"showIcon"];
    [coder encodeBool:_hideTab forKey:@"hideTab"];
}

- (instancetype)initWithCoder:(NSCoder *)coder
{
    self = [self init];
    if (self != nil) {
        self.label = [coder decodeObjectForKey:@"label"];
        self.attributedTitle = [coder decodeObjectForKey:@"attributedTitle"];
        self.toolTip = [coder decodeObjectForKey:@"toolTip"];
        self.accessoryViews = [coder decodeObjectForKey:@"accessoryViews"];
        self.image = [coder decodeObjectForKey:@"image"];
        self.themeColor = [coder decodeObjectForKey:@"themeColor"];
        self.pinned = [coder decodeBoolForKey:@"pinned"];
        self.showIcon = [coder decodeBoolForKey:@"showIcon"];
        self.hideTab = [coder decodeBoolForKey:@"hideTab"];
    }
    return self;
}

@end
