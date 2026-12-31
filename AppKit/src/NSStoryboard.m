// SPDX-License-Identifier: MIT
#import <AppKit/NSStoryboard.h>
#import <AppKit/NSViewController.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSData.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSException.h>
#import <Foundation/NSPropertyListSerialization.h>
#import <Foundation/NSURL.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsStoryboardScenesKey;
static const NSUInteger PearsStoryboardMaximumEntries = 65536;

static NSDictionary *PearsStoryboardStringMap(id value)
{
    if (![value isKindOfClass:[NSDictionary class]] ||
        [value count] > PearsStoryboardMaximumEntries)
        return [[NSDictionary alloc] init];
    NSMutableDictionary *result = [[NSMutableDictionary alloc] init];
    for (id key in value) {
        id entry = value[key];
        if ([key isKindOfClass:[NSString class]] &&
            [entry isKindOfClass:[NSString class]])
            result[key] = entry;
    }
    return [result copy];
}

static NSDictionary *PearsStoryboardReferenceMap(id value)
{
    if (![value isKindOfClass:[NSDictionary class]] ||
        [value count] > PearsStoryboardMaximumEntries)
        return [[NSDictionary alloc] init];
    NSMutableDictionary *result = [[NSMutableDictionary alloc] init];
    for (id key in value) {
        id entry = value[key];
        if ([key isKindOfClass:[NSString class]] &&
            ([entry isKindOfClass:[NSString class]] ||
             ([entry isKindOfClass:[NSDictionary class]] &&
              [entry count] <= PearsStoryboardMaximumEntries)))
            result[key] = entry;
    }
    return [result copy];
}

@implementation NSStoryboardScene
- (id)sceneController { return _sceneController; }
- (void)setSceneController:(id)controller { _sceneController = controller; }
@end

@implementation NSStoryboardSegue
+ (instancetype)segueWithIdentifier:(NSString *)identifier source:(id)source
                        destination:(id)destination performHandler:(void (^)(void))handler
{
    NSStoryboardSegue *segue = [[self alloc] initWithIdentifier:identifier
        source:source destination:destination];
    segue.performHandler = handler;
    return segue;
}
- (instancetype)initWithIdentifier:(NSString *)identifier source:(id)source
                       destination:(id)destination
{
    self = [super init];
    if (self != nil) {
        _identifier = [identifier copy];
        _sourceController = source;
        _destinationController = destination;
    }
    return self;
}
- (NSString *)identifier { return _identifier; }
- (id)sourceController { return _sourceController; }
- (id)destinationController { return _destinationController; }
- (id)performHandler { return _performHandler; }
- (void)setPerformHandler:(id)handler { _performHandler = [handler copy]; }
- (id)prepareHandler { return _prepareHandler; }
- (void)setPrepareHandler:(id)handler { _prepareHandler = [handler copy]; }
- (void)_prepare
{
    if (_prepareHandler != nil)
        ((void (^)(id, id))_prepareHandler)(_sourceController, self);
    else {
        SEL selector = sel_registerName("prepareForSegue:sender:");
        if ([_sourceController respondsToSelector:selector])
            ((void (*)(id, SEL, id, id))objc_msgSend)(_sourceController, selector,
                                                       self, nil);
    }
}
- (void)perform
{
    [self _prepare];
    if (_performHandler != nil)
        ((void (^)(void))_performHandler)();
}
- (NSString *)description
{
    return [NSString stringWithFormat:@"<%@: %p identifier=%@ source=%@ destination=%@>",
        NSStringFromClass([self class]), self, _identifier, _sourceController,
        _destinationController];
}
@end

@implementation NSStoryboard
+ (instancetype)storyboardWithName:(NSString *)name bundle:(NSBundle *)bundle
{
    return [[self alloc] initWithName:name bundle:bundle];
}
+ (instancetype)mainStoryboard
{
    NSString *name = [[NSBundle mainBundle] objectForInfoDictionaryKey:
        @"NSMainStoryboardFile"];
    return name == nil ? nil : [self storyboardWithName:name bundle:[NSBundle mainBundle]];
}
- (instancetype)initWithName:(NSString *)name bundle:(NSBundle *)bundle
{
    self = [super init];
    if (self == nil)
        return nil;
    if (![name isKindOfClass:[NSString class]] || name.length == 0)
        return nil;
    _bundle = bundle ?: [NSBundle mainBundle];
    _ownerBundle = _bundle;
    _storyboardFileName = [name copy];
    _identifierToUINibMap = [[NSMutableDictionary alloc] init];
    NSString *directory = [name stringByAppendingString:@".storyboardc"];
    NSString *plistPath = [_bundle pathForResource:@"Info" ofType:@"plist"
        inDirectory:directory];
    if (plistPath == nil)
        plistPath = [_bundle pathForResource:name ofType:@"storyboardc"];
    if (plistPath == nil)
        return nil;
    NSError *error = nil;
    NSPropertyListFormat format = (NSPropertyListFormat)0;
    NSData *data = [NSData dataWithContentsOfFile:plistPath];
    id plist = data == nil ? nil : [NSPropertyListSerialization
        propertyListWithData:data options:NSPropertyListImmutable
        format:&format error:&error];
    if (![plist isKindOfClass:[NSDictionary class]]) {
        return nil;
    }
    // TODO: Read compiled keyed-archive metadata after its class-allowlisted
    // schema is verified; this implementation accepts property-list metadata.
    id map = plist[@"NSIdentifierToNibNameMap"] ?: plist[@"identifierToNibNameMap"];
    id uuids = plist[@"NSIdentifierToUUIDMap"] ?: plist[@"identifierToUUIDMap"];
    id initial = plist[@"NSDesignatedEntryPointIdentifier"] ?:
        plist[@"designatedEntryPointIdentifier"];
    id external = plist[@"NSIdentifierToExternalStoryboardReferenceMap"];
    if (map != nil && (![map isKindOfClass:[NSDictionary class]] ||
                       [map count] > PearsStoryboardMaximumEntries)) {
        return nil;
    }
    NSMutableDictionary *validatedMap = [[NSMutableDictionary alloc] init];
    for (id key in map) {
        id value = map[key];
        if ([key isKindOfClass:[NSString class]] &&
            [value isKindOfClass:[NSString class]])
            validatedMap[key] = value;
    }
    _identifierToNibNameMap = [validatedMap copy];
    _identifierToUUIDMap = PearsStoryboardStringMap(uuids);
    _identifierToExternalStoryboardReferenceMap = PearsStoryboardReferenceMap(external);
    _designatedEntryPointIdentifier = [initial isKindOfClass:[NSString class]] ?
        [initial copy] : nil;
    _mainMenu = [plist[@"NSMainMenu"] isKindOfClass:[NSString class]] ?
        [plist[@"NSMainMenu"] copy] : nil;
    return self;
}
- (NSString *)name { return _storyboardFileName; }
- (NSBundle *)containingBundle { return _bundle; }
- (NSBundle *)storyboardBundle { return _bundle; }
- (NSString *)storyboardFileName { return _storyboardFileName; }
- (NSString *)uniqueIDForControllerIdentifier:(NSString *)identifier
{
    return [_identifierToUUIDMap[identifier] isKindOfClass:[NSString class]] ?
        _identifierToUUIDMap[identifier] : nil;
}
- (id)instantiateControllerWithIdentifier:(NSString *)identifier
{
    return [self instantiateControllerWithIdentifier:identifier creator:nil];
}
- (id)instantiateControllerWithIdentifier:(NSString *)identifier
                                  creator:(id (^)(NSCoder *))creator
{
    if (![identifier isKindOfClass:[NSString class]] || identifier.length == 0)
        return nil;
    NSString *nibName = [_identifierToNibNameMap[identifier] isKindOfClass:[NSString class]] ?
        _identifierToNibNameMap[identifier] : nil;
    if (nibName == nil)
        return nil;
    Class nibClass = NSClassFromString(@"NSNib");
    SEL initSelector = sel_registerName("initWithNibNamed:bundle:");
    SEL instantiateSelector = sel_registerName("instantiateWithOwner:topLevelObjects:");
    if (nibClass == Nil || ![nibClass instancesRespondToSelector:instantiateSelector])
        return nil;
    id nib = ((id (*)(id, SEL, id, id))objc_msgSend)(
        [nibClass alloc], initSelector, nibName, _bundle);
    if (nib == nil)
        return nil;
    NSArray *objects = nil;
    BOOL loaded = NO;
    @try {
        loaded = ((BOOL (*)(id, SEL, id, id *))objc_msgSend)(
            nib, instantiateSelector, self, &objects);
    } @catch (NSException *exception) {
        (void)exception;
        return nil;
    }
    if (!loaded || ![objects isKindOfClass:[NSArray class]])
        return nil;
    _topLevelObjects = [objects copy];
    id controller = nil;
    for (id object in objects) {
        if ([object isKindOfClass:[NSViewController class]]) {
            controller = object;
            break;
        }
    }
    // TODO: Invoke creator after the scene-decoding NSCoder lifecycle and
    // ownership contract are measured; NSNib currently supplies no such coder.
    (void)creator;
    if (controller != nil) {
        NSStoryboardScene *scene = [[NSStoryboardScene alloc] init];
        scene.sceneController = controller;
        objc_setAssociatedObject(controller, &PearsStoryboardScenesKey, scene,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return controller;
}
- (id)instantiateInitialController
{
    return [self instantiateControllerWithIdentifier:_designatedEntryPointIdentifier];
}
- (id)instantiateInitialControllerWithCreator:(id (^)(NSCoder *))creator
{
    return [self instantiateControllerWithIdentifier:_designatedEntryPointIdentifier
        creator:creator];
}
- (BOOL)_hasInitialController { return _designatedEntryPointIdentifier != nil; }
- (id)nibForControllerWithIdentifier:(id)identifier
{
    return _identifierToNibNameMap[identifier];
}
- (id)storyboardSceneForController:(id)controller
{
    id existing = objc_getAssociatedObject(controller, &PearsStoryboardScenesKey);
    if ([existing isKindOfClass:[NSStoryboardScene class]])
        return existing;
    NSStoryboardScene *scene = [[NSStoryboardScene alloc] init];
    scene.sceneController = controller;
    objc_setAssociatedObject(controller, &PearsStoryboardScenesKey, scene,
                             OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    return scene;
}
@end
