// SPDX-License-Identifier: MIT
#import <AppKit/NSPathControl.h>
#import <AppKit/NSColor.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSValue.h>
#import <Foundation/NSURL.h>

@interface NSPathControlItem ()
@end

@implementation NSPathControlItem

- (NSURL *)URL { return _URL; }
- (void)setURL:(NSURL *)value
{
    if (_URL != value) {
        _URL = [value copy];
    }
}
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value
{
    if (_title != value) {
        _title = [value copy];
    }
}
- (NSAttributedString *)attributedTitle { return _attributedTitle; }
- (void)setAttributedTitle:(NSAttributedString *)value
{
    if (_attributedTitle != value) {
        _attributedTitle = [value copy];
    }
}
- (id)image { return _image; }
- (void)setImage:(id)value
{
    if (_image != value) {
        _image = value;
    }
}
@end

@interface NSPathControlAuxiliary : NSObject {
@public
    NSMutableDictionary *values;
}
@end

@implementation NSPathControlAuxiliary
- (instancetype)init
{
    self = [super init];
    if (self != nil)
        values = [[NSMutableDictionary alloc] init];
    return self;
}
@end

@interface NSPathControl (NSPathControlStateAccess)
- (id)_pathAuxiliary;
@end

static id NSPathValue(NSPathControl *control, NSString *key)
{
    NSPathControlAuxiliary *aux = (NSPathControlAuxiliary *)[control _pathAuxiliary];
    return aux->values[key];
}

static void NSSetPathValue(NSPathControl *control, NSString *key, id value)
{
    NSPathControlAuxiliary *aux = (NSPathControlAuxiliary *)[control _pathAuxiliary];
    if (value != nil)
        aux->values[key] = value;
    else
        [aux->values removeObjectForKey:key];
}

@implementation NSPathControl

- (id)_pathAuxiliary { return _pathAux; }

- (instancetype)initWithFrame:(NSRect)frame
{
    self = [super initWithFrame:frame];
    if (self != nil) {
        _pathAux = [[NSPathControlAuxiliary alloc] init];
        NSSetPathValue(self, @"editable", @NO);
        NSSetPathValue(self, @"pathStyle", @0);
        NSSetPathValue(self, @"pathItems", @[]);
        NSSetPathValue(self, @"pathComponentCells", @[]);
    }
    return self;
}

- (void)dealloc
{
}

- (BOOL)isEditable { return [NSPathValue(self, @"editable") boolValue]; }
- (void)setEditable:(BOOL)value { NSSetPathValue(self, @"editable", @(value)); }
- (NSArray *)allowedTypes { return NSPathValue(self, @"allowedTypes"); }
- (void)setAllowedTypes:(NSArray *)value { NSSetPathValue(self, @"allowedTypes", [value copy]); }
- (NSString *)placeholderString { return NSPathValue(self, @"placeholderString"); }
- (void)setPlaceholderString:(NSString *)value { NSSetPathValue(self, @"placeholderString", [value copy]); }
- (NSAttributedString *)placeholderAttributedString { return NSPathValue(self, @"placeholderAttributedString"); }
- (void)setPlaceholderAttributedString:(NSAttributedString *)value { NSSetPathValue(self, @"placeholderAttributedString", [value copy]); }
- (NSURL *)URL { return NSPathValue(self, @"URL"); }
- (void)setURL:(NSURL *)value
{
    NSSetPathValue(self, @"URL", [value copy]);
    // TODO: Build hierarchical path items using the file-system URL semantics.
}
- (SEL)doubleAction { return (SEL)[NSPathValue(self, @"doubleAction") pointerValue]; }
- (void)setDoubleAction:(SEL)value { NSSetPathValue(self, @"doubleAction", [NSValue valueWithPointer:value]); }
- (long long)pathStyle { return [NSPathValue(self, @"pathStyle") longLongValue]; }
- (void)setPathStyle:(long long)value { NSSetPathValue(self, @"pathStyle", @(value)); }
- (NSPathControlItem *)clickedPathItem { return NSPathValue(self, @"clickedPathItem"); }
- (NSArray *)pathItems { return NSPathValue(self, @"pathItems"); }
- (void)setPathItems:(NSArray *)value { NSSetPathValue(self, @"pathItems", [value copy] ?: @[]); }
- (NSColor *)backgroundColor { return NSPathValue(self, @"backgroundColor"); }
- (void)setBackgroundColor:(NSColor *)value { NSSetPathValue(self, @"backgroundColor", [value copy]); }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)value { _delegate = value; }
- (NSMenu *)menu { return NSPathValue(self, @"menu"); }
- (void)setMenu:(NSMenu *)value { NSSetPathValue(self, @"menu", value); }
- (NSArray *)pathComponentCells { return NSPathValue(self, @"pathComponentCells"); }
- (void)setPathComponentCells:(NSArray *)value { NSSetPathValue(self, @"pathComponentCells", [value copy] ?: @[]); }

- (void)drawRect:(NSRect)dirtyRect
{
    (void)dirtyRect;
    // TODO: Render path component cells, separators, focus, and placeholder.
}

@end
