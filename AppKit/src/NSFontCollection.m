// SPDX-License-Identifier: MIT
#import <AppKit/NSFontCollection.h>
#import <AppKit/NSMutableFontCollection.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSString.h>
#import <CoreText/CTFontCollection.h>
#import <CoreText/CTFontDescriptor.h>
#import <CoreFoundation/CFArray.h>
#import <objc/runtime.h>

NSString * const NSFontCollectionAllFonts = @"allFonts";
NSString * const NSFontCollectionUser = @"user";
NSString * const NSFontCollectionFavorites = @"favorites";
NSString * const NSFontCollectionRecentlyUsed = @"recent";
NSString * const NSFontCollectionHidden = @"hidden";
NSString * const NSFontCollectionDidChangeNotification = @"NSFontCollectionDidChangeNotification";
NSString * const NSFontCollectionNameKey = @"NSFontCollectionName";
NSString * const NSFontCollectionOldNameKey = @"NSFontCollectionOldName";
NSString * const NSFontCollectionVisibilityKey = @"NSFontCollectionVisibility";
NSString * const NSFontCollectionWasRenamed = @"NSFontCollectionWasRenamed";
NSString * const NSFontCollectionWasHidden = @"NSFontCollectionWasHidden";
NSString * const NSFontCollectionWasShown = @"NSFontCollectionWasShown";

char NSFontCollectionStateKey;
static NSMutableDictionary *NSFontCollectionNamedCollections;
static NSMutableSet *NSFontCollectionHiddenNames;

static NSMutableDictionary *NSFontCollectionState(NSFontCollection *collection, BOOL create)
{
    NSMutableDictionary *state = objc_getAssociatedObject(collection, &NSFontCollectionStateKey);
    if (state == nil && create) {
        state = [@{ @"query": @[], @"excluded": @[], @"attributes": @{} } mutableCopy];
        objc_setAssociatedObject(collection, &NSFontCollectionStateKey, state,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return state;
}

static NSArray *NSFontCollectionCopyArray(NSArray *array)
{
    return [array isKindOfClass:[NSArray class]] ? [array copy] : @[];
}

@implementation NSFontCollection
+ (BOOL)supportsSecureCoding { return YES; }
+ (void)initialize
{
    if (self == [NSFontCollection class]) {
        NSFontCollectionNamedCollections = [[NSMutableDictionary alloc] init];
        NSFontCollectionHiddenNames = [[NSMutableSet alloc] init];
    }
}

+ (instancetype)fontCollectionWithName:(NSString *)name
{
    return [self fontCollectionWithName:name visibility:NSFontCollectionVisibilityUser];
}

+ (instancetype)fontCollectionWithName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility
{
    (void)visibility;
    if (![name isKindOfClass:[NSString class]]) return nil;
    @synchronized (NSFontCollectionNamedCollections) {
        NSFontCollection *collection = [NSFontCollectionNamedCollections objectForKey:name];
        if (collection == nil) {
            collection = [[self alloc] init];
            [NSFontCollectionState(collection, YES) setObject:name forKey:@"name"];
            [NSFontCollectionNamedCollections setObject:collection forKey:name];
        }
        return collection;
    }
}

+ (instancetype)fontCollectionWithDescriptors:(NSArray *)descriptors
{
    return [[self alloc] initWithDescriptors:descriptors];
}

+ (instancetype)fontCollectionWithLocale:(id)locale
{
    return [[self alloc] initWithLocale:locale];
}

+ (instancetype)fontCollectionWithAllAvailableDescriptors
{
    return [[self alloc] initWithAllAvailableDescriptors];
}

+ (NSArray *)allFontCollectionNames
{
    @synchronized (NSFontCollectionNamedCollections) {
        NSMutableArray *names = [NSMutableArray arrayWithObjects:NSFontCollectionAllFonts,
            NSFontCollectionUser, NSFontCollectionFavorites, NSFontCollectionRecentlyUsed, nil];
        for (NSString *name in NSFontCollectionNamedCollections)
            if (![NSFontCollectionHiddenNames containsObject:name]) [names addObject:name];
        return names;
    }
}
+ (NSArray *)archivableDescriptorsFrom:(id)from { return [from isKindOfClass:[NSArray class]] ? [from copy] : @[]; }
+ (BOOL)hideFontCollectionWithName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility error:(id *)error
{
    (void)visibility;
    if (error) *error = nil;
    if (![name isKindOfClass:[NSString class]]) return NO;
    @synchronized (NSFontCollectionNamedCollections) {
        if ([NSFontCollectionNamedCollections objectForKey:name] == nil) return NO;
        [NSFontCollectionHiddenNames addObject:name];
        return YES;
    }
}
+ (BOOL)renameFontCollectionWithName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility toName:(NSString *)newName error:(id *)error
{
    (void)visibility;
    if (error) *error = nil;
    if (![name isKindOfClass:[NSString class]] || ![newName isKindOfClass:[NSString class]] || newName.length == 0) return NO;
    @synchronized (NSFontCollectionNamedCollections) {
        NSFontCollection *collection = [NSFontCollectionNamedCollections objectForKey:name];
        if (collection == nil || [NSFontCollectionNamedCollections objectForKey:newName] != nil) return NO;
        [NSFontCollectionNamedCollections removeObjectForKey:name];
        [NSFontCollectionNamedCollections setObject:collection forKey:newName];
        if ([NSFontCollectionHiddenNames containsObject:name]) {
            [NSFontCollectionHiddenNames removeObject:name];
            [NSFontCollectionHiddenNames addObject:newName];
        }
        [NSFontCollectionState(collection, YES) setObject:newName forKey:@"name"];
        return YES;
    }
}
+ (BOOL)showFontCollection:(NSFontCollection *)collection withName:(NSString *)name visibility:(NSFontCollectionVisibility)visibility error:(id *)error
{
    (void)visibility;
    if (error) *error = nil;
    if (![name isKindOfClass:[NSString class]]) return NO;
    @synchronized (NSFontCollectionNamedCollections) {
        if (collection == nil) collection = [[self alloc] init];
        [NSFontCollectionState(collection, YES) setObject:name forKey:@"name"];
        [NSFontCollectionNamedCollections setObject:collection forKey:name];
        [NSFontCollectionHiddenNames removeObject:name];
        return YES;
    }
}

- (instancetype)init
{
    self = [super init];
    if (self) (void)NSFontCollectionState(self, YES);
    return self;
}

- (instancetype)initWithDescriptors:(NSArray *)descriptors
{
    self = [self init];
    if (self) [NSFontCollectionState(self, YES) setObject:NSFontCollectionCopyArray(descriptors) forKey:@"query"];
    return self;
}

- (instancetype)initWithLocale:(id)locale
{
    self = [self initWithAllAvailableDescriptors];
    if (self != nil && locale != nil)
        [NSFontCollectionState(self, YES) setObject:locale forKey:@"locale"];
    return self;
}

- (instancetype)initWithAllAvailableDescriptors
{
    return [self initWithDescriptors:@[]];
}

- (NSArray *)queryDescriptors { return NSFontCollectionCopyArray([NSFontCollectionState(self, YES) objectForKey:@"query"]); }
- (NSArray *)exclusionDescriptors { return NSFontCollectionCopyArray([NSFontCollectionState(self, YES) objectForKey:@"excluded"]); }
- (NSDictionary *)collectionAttributes { return [[NSFontCollectionState(self, YES) objectForKey:@"attributes"] copy]; }
- (id)locale { return [NSFontCollectionState(self, YES) objectForKey:@"locale"]; }
- (NSArray *)matchingDescriptors { return [self matchingDescriptorsWithOptions:nil]; }
- (NSArray *)matchingDescriptorsWithOptions:(NSDictionary *)options
{
    // TODO: Translate Core Text collection option dictionaries into CT options.
    (void)options;
    NSArray *query = [self queryDescriptors];
    if (query.count != 0) return query;
    CTFontCollectionRef collection = CTFontCollectionCreateFromAvailableFonts(NULL);
    if (collection == NULL) return @[];
    CFArrayRef descriptors = CTFontCollectionCreateMatchingFontDescriptors(collection);
    CFRelease(collection);
    if (descriptors == NULL) return @[];
    NSArray *result = [(__bridge NSArray *)descriptors copy];
    CFRelease(descriptors);
    return result ?: @[];
}
- (NSArray *)matchingDescriptorsForFamily:(NSString *)family
{ return [self matchingDescriptorsForFamily:family options:nil]; }
- (NSArray *)matchingDescriptorsForFamily:(NSString *)family options:(NSDictionary *)options
{
    (void)options;
    // TODO: Use CTFontDescriptor matching for non-dictionary descriptors.
    if (![family isKindOfClass:[NSString class]]) return @[];
    NSMutableArray *matches = [NSMutableArray array];
    for (id descriptor in [self matchingDescriptors])
        if ([descriptor isKindOfClass:[NSDictionary class]] &&
            ([[descriptor objectForKey:@"family"] isEqual:family] ||
             [[descriptor objectForKey:@"NSFontFamilyAttribute"] isEqual:family]))
            [matches addObject:descriptor];
    return matches;
}
- (id)copyWithZone:(NSZone *)zone
{
    (void)zone;
    NSFontCollection *copy = [[[self class] alloc] initWithDescriptors:[self queryDescriptors]];
    [NSFontCollectionState(copy, YES) setObject:[self exclusionDescriptors] forKey:@"excluded"];
    [NSFontCollectionState(copy, YES) setObject:[self collectionAttributes] forKey:@"attributes"];
    return copy;
}
- (id)mutableCopyWithZone:(NSZone *)zone
{
    (void)zone;
    NSMutableFontCollection *copy = [[NSMutableFontCollection alloc] initWithDescriptors:[self queryDescriptors]];
    [copy setExclusionDescriptors:[self exclusionDescriptors]];
    [copy setCollectionAttributes:[self collectionAttributes]];
    return copy;
}
- (void)encodeWithCoder:(id)coder
{
    [coder encodeObject:[self queryDescriptors] forKey:@"queryDescriptors"];
    [coder encodeObject:[self exclusionDescriptors] forKey:@"exclusionDescriptors"];
    [coder encodeObject:[self collectionAttributes] forKey:@"collectionAttributes"];
}
- (instancetype)initWithCoder:(id)coder
{
    self = [self initWithDescriptors:[coder decodeObjectOfClass:[NSArray class] forKey:@"queryDescriptors"]];
    if (self) {
        [NSFontCollectionState(self, YES) setObject:NSFontCollectionCopyArray([coder decodeObjectOfClass:[NSArray class] forKey:@"exclusionDescriptors"]) forKey:@"excluded"];
        NSDictionary *attributes = [coder decodeObjectOfClass:[NSDictionary class] forKey:@"collectionAttributes"];
        if ([attributes isKindOfClass:[NSDictionary class]]) [NSFontCollectionState(self, YES) setObject:attributes forKey:@"attributes"];
    }
    return self;
}
@end
