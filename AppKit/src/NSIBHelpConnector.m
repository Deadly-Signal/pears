// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
#import <objc/message.h>

static char NSIBHelpSourceKey;
static char NSIBHelpLabelKey;
@implementation NSIBHelpConnector
- (id)source { return objc_getAssociatedObject(self, &NSIBHelpSourceKey); }
- (void)setSource:(id)value { objc_setAssociatedObject(self, &NSIBHelpSourceKey, value, OBJC_ASSOCIATION_ASSIGN); }
- (id)destination { return _destination; }
- (void)setDestination:(id)value { _destination = value; }
- (NSString *)label { return objc_getAssociatedObject(self, &NSIBHelpLabelKey); }
- (void)setLabel:(NSString *)value { objc_setAssociatedObject(self, &NSIBHelpLabelKey, value, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (NSString *)file { return _file; }
- (void)setFile:(NSString *)value { if (_file != value) _file = [value copy]; }
- (id)marker { return _marker; }
- (void)setMarker:(id)value { if (_marker != value) _marker = [value copy]; }
- (void)establishConnection
{
    id target = _destination ?: self.source;
    SEL selector = sel_registerName("setHelp:forObject:");
    if (target && [target respondsToSelector:selector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(target, selector, _file ?: self.label, self.source);
}
- (void)instantiateWithObjectInstantiator:(id)instantiator { (void)instantiator; [self establishConnection]; }
- (void)replaceObject:(id)object withObject:(id)replacement
{ if (self.source == object) self.source = replacement; if (_destination == object) _destination = replacement; }
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:_destination forKey:@"NSDestination"];
    [coder encodeObject:_file forKey:@"NSFile"];
    [coder encodeObject:_marker forKey:@"NSMarker"];
    [coder encodeObject:self.source forKey:@"NSSource"];
    [coder encodeObject:self.label forKey:@"NSLabel"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super init];
    if (self) {
        _destination = [coder decodeObjectForKey:@"NSDestination"];
        _file = [[coder decodeObjectForKey:@"NSFile"] copy];
        _marker = [[coder decodeObjectForKey:@"NSMarker"] copy];
        self.source = [coder decodeObjectForKey:@"NSSource"];
        self.label = [coder decodeObjectForKey:@"NSLabel"];
    }
    return self;
}
@end
