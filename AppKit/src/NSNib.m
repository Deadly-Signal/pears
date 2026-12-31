// SPDX-License-Identifier: MIT
#import <AppKit/NSNib.h>
#import <AppKit/NSStoryboard.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSBundle.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSKeyedArchiver.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSError.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char NSNibAXSourceKey;

static id NibDecode(id coder, NSString *key)
{
    SEL safeSelector = sel_registerName("decodeObjectOfClasses:forKey:");
    if ([coder respondsToSelector:safeSelector]) {
        NSSet *classes = [NSSet setWithObjects:[NSObject class], [NSString class],
                          [NSArray class], [NSDictionary class], [NSData class], nil];
        return ((id (*)(id, SEL, id, id))objc_msgSend)(coder, safeSelector, classes, key);
    }
    return nil;
}

@implementation NSNib
- (instancetype)initWithContentsOfURL:(NSURL *)url
{
    if (url == nil || ![url respondsToSelector:@selector(isFileURL)] || ![url isFileURL])
        return nil;
    NSData *data = [NSData dataWithContentsOfURL:url];
    if (data == nil)
        return nil;
    self = [self initWithNibData:data bundle:nil];
    if (self != nil)
        _path = [[url path] copy];
    return self;
}

- (instancetype)initWithNibData:(NSData *)data bundle:(NSBundle *)bundle
{
    if (data == nil)
        return nil;
    self = [super init];
    if (self != nil) {
        _data = [data copy];
        _bundle = bundle;
        _flags._isKeyed = 1;
    }
    return self;
}

- (instancetype)initWithNibNamed:(NSString *)name bundle:(NSBundle *)bundle
{
    if (name == nil || [name length] == 0)
        return nil;
    NSBundle *sourceBundle = bundle ?: [NSBundle mainBundle];
    NSURL *url = [sourceBundle URLForResource:name withExtension:@"nib"];
    if (url == nil)
        return nil;
    self = [self initWithContentsOfURL:url];
    if (self != nil)
        _bundle = sourceBundle;
    return self;
}

- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects
{
    if (objects != NULL)
        *objects = nil;
    if (_data == nil)
        return NO;
    Class unarchiverClass = NSClassFromString(@"NSKeyedUnarchiver");
    SEL selector = sel_registerName("unarchivedObjectOfClasses:fromData:error:");
    if (unarchiverClass == Nil || ![unarchiverClass respondsToSelector:selector])
        return NO;
    NSError *error = nil;
    NSMutableSet *allowed = [NSMutableSet setWithObjects:[NSObject class],
        [NSString class], [NSArray class], [NSDictionary class], [NSData class],
        [NSNibConnector class], [NSNibOutletConnector class],
         [NSNibControlConnector class], [NSNibBindingConnector class],
         [NSNibAXAttributeConnector class], [NSNibAXRelationshipConnector class],
         [NSNibAuxiliaryActionConnector class], [NSNibOutletCollectionConnector class],
         [NSNibExternalObjectEntry class], [NSNibExternalObjectPlaceholder class],
         [NSIBHelpConnector class], [NSIBObjectData class],
         [NSIBUserDefinedRuntimeAttributesConnector class],
         [NSStoryboardSegueTemplate class], [NSStoryboardShowSegueTemplate class],
         [NSStoryboardModalSegueTemplate class], [NSStoryboardPopoverSegueTemplate class],
         [NSStoryboardSheetSegueTemplate class], [NSStoryboardEmbedSegueTemplate class],
         [NSStoryboardControllerPlaceholder class], nil];
    for (NSString *name in @[@"NSView", @"NSWindow", @"NSButton", @"NSTextField",
                              @"NSBox", @"NSScrollView", @"NSViewController"]) {
        Class candidate = NSClassFromString(name);
        if (candidate != Nil) [allowed addObject:candidate];
    }
    id root = ((id (*)(id, SEL, id, id, id *))objc_msgSend)
        (unarchiverClass, selector, allowed, _data, &error);
    if (root == nil)
        return NO;
    NSArray *decodedObjects = [root isKindOfClass:[NSArray class]] ? root : @[root];
    NSMutableArray *topLevel = [decodedObjects mutableCopy];
    for (id object in decodedObjects) {
        if ([object isKindOfClass:[NSNibConnector class]]) {
            NSNibConnector *connector = object;
            if ([connector source] == nil)
                [connector setSource:owner];
            [connector establishConnection];
        } else if ([object isKindOfClass:[NSIBHelpConnector class]]) {
            NSIBHelpConnector *connector = object;
            if ([connector source] == nil) [connector setSource:owner];
            [connector establishConnection];
        } else if ([object isKindOfClass:[NSIBUserDefinedRuntimeAttributesConnector class]]) {
            [(NSIBUserDefinedRuntimeAttributesConnector *)object establishConnection];
        } else if ([object isKindOfClass:[NSIBObjectData class]]) {
            [(NSIBObjectData *)object nibInstantiateWithOwner:owner topLevelObjects:topLevel];
        }
        if ([object isKindOfClass:[NSStoryboardSegueTemplate class]] &&
            [owner isKindOfClass:[NSStoryboard class]]) {
            NSStoryboardSegueTemplate *template = object;
            template.storyboard = owner;
        }
    }
    if (objects != NULL)
        *objects = topLevel;
    return YES;
}

- (BOOL)instantiateNibWithOwner:(id)owner topLevelObjects:(NSArray **)objects
{
    return [self instantiateWithOwner:owner topLevelObjects:objects];
}

- (BOOL)instantiateNibWithExternalNameTable:(NSDictionary *)table
{
    id owner = [table respondsToSelector:@selector(objectForKey:)]
        ? [table objectForKey:@"NSOwner"] : nil;
    NSArray *objects = nil;
    return [self instantiateWithOwner:owner topLevelObjects:&objects];
}

- (void)setInheritsDecodeTimeBundlePath:(BOOL)value
{
    _flags._inheritsDecodeTimeBundle = value ? 1 : 0;
    _flags._inheritsDecodeTimePath = value ? 1 : 0;
}
- (BOOL)inheritsDecodeTimeBundlePath
{
    return _flags._inheritsDecodeTimeBundle || _flags._inheritsDecodeTimePath;
}
- (void)encodeWithCoder:(id)coder
{
    if ([coder respondsToSelector:@selector(encodeObject:forKey:)]) {
        [coder encodeObject:_data forKey:@"NSNibData"];
        [coder encodeObject:_path forKey:@"NSNibPath"];
    }
}
- (instancetype)initWithCoder:(id)coder
{
    NSData *data = NibDecode(coder, @"NSNibData");
    self = [self initWithNibData:data bundle:nil];
    if (self != nil)
        _path = [NibDecode(coder, @"NSNibPath") copy];
    return self;
}
@end

@implementation NSNibConnector
@synthesize source = _source, destination = _destination, label = _label;
- (instancetype)init { return [super init]; }
- (void)establishConnection { }
- (void)teardownConnection { }
- (void)instantiateWithObjectInstantiator:(id)instantiator
{
    (void)instantiator;
    [self establishConnection];
}
- (void)replaceObject:(id)object withObject:(id)replacement
{
    if (_source == object) _source = replacement;
    if (_destination == object) _destination = replacement;
}
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:_source forKey:@"NSSource"];
    [coder encodeObject:_destination forKey:@"NSDestination"];
    [coder encodeObject:_label forKey:@"NSLabel"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super init];
    if (self != nil) {
        _source = NibDecode(coder, @"NSSource");
        _destination = NibDecode(coder, @"NSDestination");
        _label = [NibDecode(coder, @"NSLabel") copy];
    }
    return self;
}
@end

@implementation NSNibOutletConnector
@synthesize childControllerCreationSelectorName = _childControllerCreationSelectorName;
- (void)establishConnection
{
    id source = self.source, destination = self.destination;
    NSString *label = self.label;
    if (source == nil || destination == nil || [label length] == 0)
        return;
    NSString *prefix = [[label substringToIndex:1] uppercaseString];
    NSString *setterName = [@"set" stringByAppendingString:
        [prefix stringByAppendingString:[label substringFromIndex:1]]];
    SEL setter = NSSelectorFromString([setterName stringByAppendingString:@":"]);
    if ([source respondsToSelector:setter])
        ((void (*)(id, SEL, id))objc_msgSend)(source, setter, destination);
    else if ([source respondsToSelector:NSSelectorFromString(label)])
        ((void (*)(id, SEL, id))objc_msgSend)(source, NSSelectorFromString(label), destination);
}
- (void)teardownConnection
{
    id source = self.source;
    NSString *label = self.label;
    if (source == nil || [label length] == 0) return;
    NSString *capitalized = [[label substringToIndex:1] uppercaseString];
    NSString *setterName = [@"set" stringByAppendingString:
        [capitalized stringByAppendingString:[label substringFromIndex:1]]];
    SEL setter = NSSelectorFromString([setterName stringByAppendingString:@":"]);
    if ([source respondsToSelector:setter])
        ((void (*)(id, SEL, id))objc_msgSend)(source, setter, nil);
}
- (void)encodeWithCoder:(id)coder
{
    [super encodeWithCoder:coder];
    [coder encodeObject:_childControllerCreationSelectorName forKey:@"NSChildControllerCreationSelectorName"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super initWithCoder:coder];
    if (self != nil)
        _childControllerCreationSelectorName = [NibDecode(coder, @"NSChildControllerCreationSelectorName") copy];
    return self;
}
@end

@implementation NSNibControlConnector
- (void)establishConnection
{
    id source = self.source, destination = self.destination;
    SEL action = NSSelectorFromString(self.label);
    if (source != nil && destination != nil && action != NULL &&
        [destination respondsToSelector:action] &&
        [source respondsToSelector:@selector(setTarget:)] &&
        [source respondsToSelector:@selector(setAction:)]) {
        ((void (*)(id, SEL, id))objc_msgSend)(source, @selector(setTarget:), destination);
        ((void (*)(id, SEL, SEL))objc_msgSend)(source, @selector(setAction:), action);
    }
}
- (void)teardownConnection
{
    id source = self.source;
    if (source == nil) return;
    if ([source respondsToSelector:@selector(setTarget:)])
        ((void (*)(id, SEL, id))objc_msgSend)(source, @selector(setTarget:), nil);
    if ([source respondsToSelector:@selector(setAction:)])
        ((void (*)(id, SEL, SEL))objc_msgSend)(source, @selector(setAction:), NULL);
}
@end

@implementation NSNibBindingConnector
@synthesize binding = _binding, keyPath = _keyPath, options = _options;
- (instancetype)init { return [super init]; }
- (void)establishConnection
{
    id source = self.source, destination = self.destination;
    if (_nibBindingConnectorFlags._hasEstablishedConnection || source == nil ||
        destination == nil || _binding == nil || _keyPath == nil ||
        ![destination respondsToSelector:@selector(bind:toObject:withKeyPath:options:)])
        return;
    ((void (*)(id, SEL, id, id, id, id))objc_msgSend)(destination,
        @selector(bind:toObject:withKeyPath:options:), _binding, source, _keyPath, _options);
    _nibBindingConnectorFlags._hasEstablishedConnection = 1;
}
- (void)teardownConnection
{
    id destination = self.destination;
    if (_nibBindingConnectorFlags._hasEstablishedConnection &&
        [destination respondsToSelector:@selector(unbind:)]) {
        ((void (*)(id, SEL, id))objc_msgSend)(destination, @selector(unbind:), _binding);
        _nibBindingConnectorFlags._hasEstablishedConnection = 0;
    }
}
- (void)encodeWithCoder:(id)coder
{
    [super encodeWithCoder:coder];
    [coder encodeObject:_binding forKey:@"NSBinding"];
    [coder encodeObject:_keyPath forKey:@"NSKeyPath"];
    [coder encodeObject:_options forKey:@"NSOptions"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super initWithCoder:coder];
    if (self != nil) {
        _binding = [NibDecode(coder, @"NSBinding") copy];
        _keyPath = [NibDecode(coder, @"NSKeyPath") copy];
        _options = [NibDecode(coder, @"NSOptions") copy];
    }
    return self;
}
- (void)replaceObject:(id)object withObject:(id)replacement
{
    [super replaceObject:object withObject:replacement];
    if (_previousConnector == object) _previousConnector = replacement;
}
@end

@implementation NSNibAXAttributeConnector
- (NSString *)attributeType { return _attributeType; }
- (void)setAttributeType:(NSString *)value { if (_attributeType != value) _attributeType = [value copy]; }
- (NSString *)attributeValue { return _attributeValue; }
- (void)setAttributeValue:(NSString *)value { if (_attributeValue != value) _attributeValue = [value copy]; }
- (id)source { return objc_getAssociatedObject(self, &NSNibAXSourceKey); }
- (void)setSource:(id)value { objc_setAssociatedObject(self, &NSNibAXSourceKey, value, OBJC_ASSOCIATION_ASSIGN); }
- (id)destination { return _destination; }
- (void)setDestination:(id)value { _destination = value; }
- (NSString *)label { return _attributeType; }
- (void)setLabel:(NSString *)value { [self setAttributeType:value]; }
- (void)establishConnection
{
    id destination = _destination;
    SEL selector = sel_registerName("accessibilitySetValue:forAttribute:");
    if (destination != nil && [destination respondsToSelector:selector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(destination, selector, _attributeValue, _attributeType);
}
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:_destination forKey:@"NSDestination"];
    [coder encodeObject:_attributeType forKey:@"NSAttributeType"];
    [coder encodeObject:_attributeValue forKey:@"NSAttributeValue"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [super init];
    if (self != nil) {
        _destination = NibDecode(coder, @"NSDestination");
        _attributeType = [NibDecode(coder, @"NSAttributeType") copy];
        _attributeValue = [NibDecode(coder, @"NSAttributeValue") copy];
    }
    return self;
}
@end

@implementation NSNibAXRelationshipConnector
- (BOOL)_isAXConnector { return YES; }
- (void)establishConnection
{
    id source = self.source, destination = self.destination;
    SEL selector = sel_registerName("accessibilitySetValue:forAttribute:");
    if (source != nil && destination != nil && self.label != nil &&
        [source respondsToSelector:selector])
        ((void (*)(id, SEL, id, id))objc_msgSend)(source, selector, destination, self.label);
}
@end
