// SPDX-License-Identifier: MIT
#import <AppKit/NSTextToken.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@implementation NSTextToken
- (instancetype)initWithRepresentedObject:(id)object title:(NSString *)title
{ self = [super init]; if (self) { _representedObject = [object copy]; _title = [title copy]; } return self; }
- (instancetype)initWithRepresentedValue:(id)value title:(NSString *)title
{ return [self initWithRepresentedObject:value title:title]; }
- (id)representedObject { return _representedObject; }
- (void)setRepresentedObject:(id)value { if (_representedObject != value) { _representedObject = [value copy]; } }
- (NSString *)title { return _title; }
- (void)setTitle:(NSString *)value { if (_title != value) { _title = [value copy]; } }
- (id)image { return _image; }
- (void)setImage:(id)value { if (_image != value) { _image = [value copy]; } }
- (id)menu { return _menu; }
- (void)setMenu:(id)value { if (_menu != value) { _menu = value; } }
- (id)copyWithZone:(NSZone *)zone
{ NSTextToken *copy = [[[self class] allocWithZone:zone] initWithRepresentedObject:_representedObject title:_title]; copy.image = _image; copy.menu = _menu; return copy; }
- (NSUInteger)hash { return [_representedObject hash] ^ [_title hash]; }
- (BOOL)isEqual:(id)object
{ return object == self || ([object isKindOfClass:[NSTextToken class]] && ((_representedObject == [object representedObject]) || [_representedObject isEqual:[object representedObject]]) && ((_title == [object title]) || [_title isEqual:[object title]])); }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %p %@>", NSStringFromClass([self class]), self, _title]; }
@end
