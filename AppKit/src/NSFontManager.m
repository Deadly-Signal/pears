// SPDX-License-Identifier: MIT
#import <AppKit/NSFontManager.h>
#import <AppKit/NSFontPanel.h>
#import <AppKit/NSFont.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSMutableSet.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSOrderedSet.h>
#import <Foundation/NSFileManager.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSProcessInfo.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSObjCRuntime.h>
#import <limits.h>
#import <CoreText/CTFont.h>
#import <CoreText/CTFontCollection.h>
#import <CoreText/CTFontDescriptor.h>
#import <CoreText/CTFontManager.h>
#import <CoreFoundation/CFArray.h>
#import <objc/runtime.h>
#import <objc/message.h>
#import <math.h>

static NSFontManager *NSFontManagerSharedInstance;
static Class NSFontManagerFactoryClass;
static NSArray *NSFontManagerFontNames;
static NSArray *NSFontManagerFamilyNames;
static NSObject *NSFontManagerFontNamesLock = nil;
static char NSFontManagerCollectionsKey;
static char NSFontManagerCollectionsLoadedKey;

static NSString *NSFontManagerCollectionsPath(void)
{
    NSString *home = NSHomeDirectory();
    if (home.length == 0) return nil;
    return [home stringByAppendingPathComponent:
        @"Library/FontCollections/pearOS-font-collections.plist"];
}

static NSString *NSFontManagerCollectionKey(id name)
{
    return [name isKindOfClass:[NSString class]]
        ? [name lowercaseString] : nil;
}

static NSString *NSFontManagerExistingCollectionKey(NSDictionary *collections,
                                                     NSString *name)
{
    NSString *normalized = NSFontManagerCollectionKey(name);
    if ([collections objectForKey:normalized] != nil) return normalized;
    for (NSString *candidate in collections)
        if ([candidate caseInsensitiveCompare:name] == NSOrderedSame)
            return candidate;
    return nil;
}

static NSArray *NSFontManagerPropertyListDescriptors(NSArray *descriptors)
{
    NSMutableArray *result = [NSMutableArray array];
    for (id descriptor in descriptors) {
        if ([descriptor isKindOfClass:[NSDictionary class]] ||
            [descriptor isKindOfClass:[NSString class]])
            [result addObject:descriptor];
    }
    return result;
}

static NSArray *NSFontManagerCopyFamilyNames(void)
{
    CTFontCollectionRef collection = CTFontCollectionCreateFromAvailableFonts(NULL);
    if (collection == NULL) {
        return @[];
    }

    CFArrayRef descriptors = CTFontCollectionCreateMatchingFontDescriptors(collection);
    CFRelease(collection);
    if (descriptors == NULL) {
        return @[];
    }

    NSMutableSet *families = [NSMutableSet set];
    CFIndex count = CFArrayGetCount(descriptors);
    for (CFIndex index = 0; index < count; index++) {
        CTFontDescriptorRef descriptor = (CTFontDescriptorRef)CFArrayGetValueAtIndex(descriptors, index);
        CFStringRef family = (CFStringRef)CTFontDescriptorCopyAttribute(descriptor, kCTFontFamilyNameAttribute);
        if (family != NULL) {
            [families addObject:(__bridge NSString *)family];
            CFRelease(family);
        }
    }
    CFRelease(descriptors);
    return [[families allObjects] sortedArrayUsingSelector:@selector(compare:)];
}

static NSArray *NSFontManagerCopyFontNames(void)
{
    CFArrayRef names = CTFontManagerCopyAvailablePostScriptNames();
    if (names == NULL) {
        return @[];
    }
    NSArray *result = [(__bridge NSArray *)names copy];
    CFRelease(names);
    return result;
}

static long long NSFontManagerWeightDistance(long long left, long long right)
{
    /* Compare without overflowing when callers pass extreme weight values. */
    if (left >= right) {
        unsigned long long distance = (unsigned long long)left -
                                      (unsigned long long)right;
        return distance > (unsigned long long)LLONG_MAX ? LLONG_MAX : (long long)distance;
    }
    unsigned long long distance = (unsigned long long)right -
                                  (unsigned long long)left;
    return distance > (unsigned long long)LLONG_MAX ? LLONG_MAX : (long long)distance;
}

@implementation NSFontManager

+ (void)initialize
{
    if (self == [NSFontManager class]) {
        NSFontManagerFontNamesLock = [[NSObject alloc] init];
    }
}

+ (instancetype)sharedFontManager
{
    @synchronized(self) {
        if (NSFontManagerSharedInstance == nil) {
            Class factory = NSFontManagerFactoryClass ?: self;
            NSFontManagerSharedInstance = [[factory alloc] init];
        }
        return NSFontManagerSharedInstance;
    }
}

+ (void)setFontManagerFactory:(Class)factory
{
    @synchronized(self) {
        NSFontManagerFactoryClass = factory;
        NSFontManagerSharedInstance = nil;
    }
}

- (instancetype)init
{
    self = [super init];
    if (self) {
        _fmFlags.disabled = 0;
    }
    return self;
}

- (BOOL)isMultiple { return _fmFlags.multipleFont != 0; }
- (NSFont *)selectedFont { return _selFont; }
- (NSFont *)currentFont { return _selFont; }
- (BOOL)isEnabled { return _fmFlags.disabled == 0; }

- (void)setEnabled:(BOOL)enabled
{
    _fmFlags.disabled = !enabled;
    if ([_panel respondsToSelector:@selector(setEnabled:)]) {
        [_panel setEnabled:enabled];
    }
}

- (SEL)action { return _action; }
- (void)setAction:(SEL)action { _action = action; }
- (id)delegate { return _delegate; }
- (void)setDelegate:(id)delegate { _delegate = delegate; }
- (id)target { return _target; }
- (void)setTarget:(id)target { _target = target; }

- (void)setSelectedFont:(NSFont *)font isMultiple:(BOOL)multiple
{
    _selFont = font;
    _fmFlags.multipleFont = multiple;
}

- (NSFont *)convertFont:(NSFont *)font toSize:(double)size
{
    if (font == nil) return nil;
    if (!(size > 0.0)) size = 12.0;
    if (![font respondsToSelector:@selector(fontName)]) {
        return nil;
    }
    id name = [font fontName];
    if (name == nil || ![NSFont instancesRespondToSelector:@selector(fontWithName:size:)]) {
        return nil;
    }
    return ((id (*)(id, SEL, id, double))objc_msgSend)(NSFont.class, @selector(fontWithName:size:), name, size);
}

- (NSFont *)convertWeight:(BOOL)upFlag ofFont:(NSFont *)font
{
    if (font == nil) return nil;
    long long weight = [self weightOfFont:font];
    if (upFlag) {
        if (weight < 14) weight++;
    } else if (weight > 0) {
        weight--;
    }
    SEL familySelector = sel_registerName("familyName");
    NSString *family = [font respondsToSelector:familySelector]
        ? ((id (*)(id, SEL))objc_msgSend)(font, familySelector) : nil;
    NSFont *converted = [self fontWithFamily:family
        traits:[self traitsOfFont:font] weight:weight size:[font pointSize]];
    return converted ?: font;
}

- (NSFont *)convertFont:(NSFont *)font toHaveTrait:(unsigned long long)trait
{
    if (font == nil) {
        return nil;
    }
    if (![font respondsToSelector:@selector(fontDescriptor)]) {
        return font;
    }
    id descriptor = [font fontDescriptor];
    if (![descriptor respondsToSelector:@selector(symbolicTraits)] ||
        ![descriptor respondsToSelector:@selector(fontDescriptorWithSymbolicTraits:)]) {
        return font;
    }
    unsigned long long currentTraits = ((unsigned long long (*)(id, SEL))objc_msgSend)(
        descriptor, @selector(symbolicTraits));
    if ((currentTraits & trait) == trait) {
        return font;
    }
    id converted = ((id (*)(id, SEL, unsigned long long))objc_msgSend)(
        descriptor, @selector(fontDescriptorWithSymbolicTraits:), currentTraits | trait);
    if (converted == nil) return font;
    if (![NSFont instancesRespondToSelector:@selector(fontWithDescriptor:size:)]) {
        return font;
    }
    return ((id (*)(id, SEL, id, double))objc_msgSend)(NSFont.class, @selector(fontWithDescriptor:size:), converted, [font pointSize]) ?: font;
}

- (NSFont *)convertFont:(NSFont *)font toNotHaveTrait:(unsigned long long)trait
{
    if (font == nil || ![font respondsToSelector:@selector(fontDescriptor)]) return font;
    id descriptor = [font fontDescriptor];
    if (![descriptor respondsToSelector:@selector(symbolicTraits)] ||
        ![descriptor respondsToSelector:@selector(fontDescriptorWithSymbolicTraits:)] ||
        ![NSFont instancesRespondToSelector:@selector(fontWithDescriptor:size:)]) return font;
    unsigned long long current = ((unsigned long long (*)(id, SEL))objc_msgSend)(descriptor, @selector(symbolicTraits));
    id converted = ((id (*)(id, SEL, unsigned long long))objc_msgSend)(
        descriptor, @selector(fontDescriptorWithSymbolicTraits:), current & ~trait);
    return converted ? ((id (*)(id, SEL, id, double))objc_msgSend)(
        NSFont.class, @selector(fontWithDescriptor:size:), converted, [font pointSize]) ?: font : font;
}

- (NSFont *)convertFont:(NSFont *)font
{
    return [self convertFont:font toApproximateTraits:[self traitsOfFont:font]];
}

- (NSFont *)convertFont:(NSFont *)font toFamily:(NSString *)family
{
    if (font == nil || family.length == 0) return font;
    return [self fontWithFamily:family traits:[self traitsOfFont:font]
                         weight:[self weightOfFont:font] size:[font pointSize]] ?: font;
}

- (NSFont *)convertFont:(NSFont *)font toFace:(NSString *)face
{
    if (font == nil || face.length == 0) return font;
    SEL familySelector = sel_registerName("familyName");
    id family = [font respondsToSelector:familySelector]
        ? ((id (*)(id, SEL))objc_msgSend)(font, familySelector) : nil;
    NSArray *members = [self availableMembersOfFontFamily:family];
    for (NSString *name in members) {
        CTFontRef ctFont = CTFontCreateWithName((__bridge CFStringRef)name, [font pointSize], NULL);
        if (ctFont == NULL) continue;
        CFStringRef faceName = CTFontCopyName(ctFont, kCTFontStyleNameKey);
        BOOL matches = faceName != NULL && [(__bridge NSString *)faceName caseInsensitiveCompare:face] == NSOrderedSame;
        if (faceName) CFRelease(faceName);
        CFRelease(ctFont);
        if (matches) return ((id (*)(id, SEL, id, double))objc_msgSend)(
            NSFont.class, @selector(fontWithName:size:), name, [font pointSize]);
    }
    return font;
}

- (NSFont *)convertFont:(NSFont *)font toApproximateTraits:(unsigned long long)traits
{
    if (font == nil) return nil;
    NSArray *names = [self availableFontNamesWithTraits:traits];
    SEL familySelector = sel_registerName("familyName");
    NSString *family = [font respondsToSelector:familySelector]
        ? ((id (*)(id, SEL))objc_msgSend)(font, familySelector) : nil;
    NSFont *best = family ? [self fontWithFamily:family traits:traits
        weight:[self weightOfFont:font] size:[font pointSize]] : nil;
    if (best != nil || names.count == 0) return best ?: font;
    for (NSString *name in names) {
        NSFont *candidate = ((id (*)(id, SEL, id, double))objc_msgSend)(
            NSFont.class, @selector(fontWithName:size:), name, [font pointSize]);
        if (candidate != nil) return candidate;
    }
    return font;
}

- (NSArray *)availableFontNamesWithTraits:(unsigned long long)traits
{
    NSMutableArray *matches = [NSMutableArray array];
    for (NSString *name in [self availableFonts]) {
        CTFontRef font = CTFontCreateWithName((__bridge CFStringRef)name, 12.0, NULL);
        if (font == NULL) continue;
        BOOL matchesTraits = (((unsigned long long)CTFontGetSymbolicTraits(font) & traits) == traits);
        CFRelease(font);
        if (matchesTraits) [matches addObject:name];
    }
    return [matches sortedArrayUsingSelector:@selector(compare:)];
}

- (unsigned long long)convertFontTraits:(unsigned long long)traits
{
    NSFont *selected = self.selectedFont;
    return selected == nil ? traits : [self traitsOfFont:
        [self convertFont:selected toApproximateTraits:traits]];
}

- (BOOL)fontNamed:(NSString *)name hasTraits:(unsigned long long)traits
{
    if (name == nil || ![name isKindOfClass:[NSString class]]) return NO;
    NSFont *font = ((id (*)(id, SEL, id, double))objc_msgSend)(
        NSFont.class, @selector(fontWithName:size:), name, 12.0);
    return font != nil && ([self traitsOfFont:font] & traits) == traits;
}

- (NSString *)fontNameWithFamily:(NSString *)family traits:(unsigned long long)traits
                           weight:(long long)weight
{
    NSFont *font = [self fontWithFamily:family traits:traits weight:weight size:12.0];
    return [font respondsToSelector:@selector(fontName)] ? [font fontName] : nil;
}

- (NSArray *)availableFontNamesMatchingFontDescriptor:(id)descriptor
{
    if (descriptor == nil) return @[];
    unsigned long long traits = [descriptor respondsToSelector:@selector(symbolicTraits)]
        ? ((unsigned long long (*)(id, SEL))objc_msgSend)(descriptor,
            @selector(symbolicTraits)) : 0;
    id family = [descriptor respondsToSelector:@selector(objectForKey:)]
        ? ((id (*)(id, SEL, id))objc_msgSend)(descriptor, @selector(objectForKey:),
            (__bridge NSString *)kCTFontFamilyNameAttribute) : nil;
    NSMutableArray *matches = [NSMutableArray array];
    for (NSString *name in self.availableFonts) {
        NSFont *font = ((id (*)(id, SEL, id, double))objc_msgSend)(
            NSFont.class, @selector(fontWithName:size:), name, 12.0);
        if (font == nil || ([self traitsOfFont:font] & traits) != traits) continue;
        if (family != nil &&
            [[font familyName] caseInsensitiveCompare:family] != NSOrderedSame)
            continue;
        [matches addObject:name];
    }
    return matches;
}

- (NSMutableDictionary *)_mutableFontCollections
{
    NSMutableDictionary *collections = objc_getAssociatedObject(self, &NSFontManagerCollectionsKey);
    if (collections == nil) {
        collections = [NSMutableDictionary dictionary];
        NSString *path = NSFontManagerCollectionsPath();
        NSDictionary *saved = path == nil ? nil :
            [NSDictionary dictionaryWithContentsOfFile:path];
        if ([saved isKindOfClass:[NSDictionary class]]) {
            [saved enumerateKeysAndObjectsUsingBlock:^(id name, id descriptors, BOOL *stop) {
                (void)stop;
                if ([name isKindOfClass:[NSString class]] &&
                    [descriptors isKindOfClass:[NSArray class]])
                    collections[name] = [NSFontManagerPropertyListDescriptors(descriptors) mutableCopy];
            }];
        }
        objc_setAssociatedObject(self, &NSFontManagerCollectionsLoadedKey, @YES,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        objc_setAssociatedObject(self, &NSFontManagerCollectionsKey, collections,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return collections;
}

- (void)_persistFontCollections
{
    NSMutableDictionary *propertyList = [NSMutableDictionary dictionary];
    [[self _mutableFontCollections] enumerateKeysAndObjectsUsingBlock:
        ^(id name, id descriptors, BOOL *stop) {
            (void)stop;
            if ([name isKindOfClass:[NSString class]] &&
                [descriptors isKindOfClass:[NSArray class]])
                propertyList[name] = NSFontManagerPropertyListDescriptors(descriptors);
        }];
    NSString *path = NSFontManagerCollectionsPath();
    if (path == nil) return;
    NSString *directory = [path stringByDeletingLastPathComponent];
    NSError *error = nil;
    if (![[NSFileManager defaultManager] createDirectoryAtPath:directory
                                    withIntermediateDirectories:YES
                                                     attributes:@{} error:&error])
        return;
    [propertyList writeToFile:path atomically:YES];
}

- (NSArray *)collectionNames
{
    NSMutableArray *names = [[[self _mutableFontCollections] allKeys] mutableCopy];
    for (NSString *family in self.availableFontFamilies) {
        if ([family isKindOfClass:[NSString class]] &&
            [names indexOfObjectPassingTest:^BOOL(id name, NSUInteger idx, BOOL *stop) {
                (void)idx; (void)stop;
                return [name caseInsensitiveCompare:family] == NSOrderedSame;
            }] == NSNotFound)
            [names addObject:family];
    }
    return [names
        sortedArrayUsingSelector:@selector(localizedCaseInsensitiveCompare:)];
}

- (NSArray *)fontDescriptorsInCollection:(id)collection
{
    if (![collection isKindOfClass:[NSString class]]) return @[];
    NSMutableDictionary *collections = [self _mutableFontCollections];
    NSString *key = NSFontManagerExistingCollectionKey(collections, collection);
    NSArray *descriptors = key == nil ? nil : [collections objectForKey:key];
    if (descriptors == nil) {
        for (NSString *family in self.availableFontFamilies)
            if ([family caseInsensitiveCompare:collection] == NSOrderedSame)
                return [self availableMembersOfFontFamily:family];
    }
    return descriptors ?: @[];
}

- (BOOL)addCollection:(id)collection options:(unsigned long long)options
{
    (void)options;
    if (![collection isKindOfClass:[NSString class]] || [collection length] == 0 ||
        NSFontManagerExistingCollectionKey([self _mutableFontCollections], collection) != nil) return NO;
    [[self _mutableFontCollections] setObject:[NSMutableArray array]
                                       forKey:NSFontManagerCollectionKey(collection)];
    [self _persistFontCollections];
    return YES;
}

- (BOOL)removeCollection:(id)collection
{
    if (![collection isKindOfClass:[NSString class]]) return NO;
    NSString *key = nil;
    for (NSString *candidate in [self _mutableFontCollections])
        if ([candidate caseInsensitiveCompare:collection] == NSOrderedSame) { key = candidate; break; }
    if (key == nil) return NO;
    [[self _mutableFontCollections] removeObjectForKey:key];
    [self _persistFontCollections];
    return YES;
}

- (void)addFontDescriptors:(NSArray *)descriptors toCollection:(id)collection
{
    if (![collection isKindOfClass:[NSString class]] || ![descriptors isKindOfClass:[NSArray class]]) return;
    NSMutableDictionary *collections = [self _mutableFontCollections];
    NSString *key = NSFontManagerExistingCollectionKey(collections, collection)
        ?: NSFontManagerCollectionKey(collection);
    NSMutableArray *entries = [collections objectForKey:key];
    if (entries == nil) {
        entries = [NSMutableArray array];
        [collections setObject:entries forKey:key];
    }
    for (id descriptor in descriptors) {
        if (![descriptor isKindOfClass:[NSDictionary class]] &&
            ![descriptor isKindOfClass:[NSString class]]) continue;
        if (![entries containsObject:descriptor]) [entries addObject:descriptor];
    }
    [self _persistFontCollections];
}

- (void)removeFontDescriptors:(NSArray *)descriptors fromCollection:(id)collection
{
    if (![descriptors isKindOfClass:[NSArray class]] ||
        ![collection isKindOfClass:[NSString class]]) return;
    NSMutableDictionary *collections = [self _mutableFontCollections];
    NSMutableArray *entries = nil;
    for (NSString *candidate in collections)
        if ([candidate caseInsensitiveCompare:collection] == NSOrderedSame) {
            entries = collections[candidate]; break;
        }
    if (entries == nil) return;
    for (id descriptor in descriptors) [entries removeObject:descriptor];
    [self _persistFontCollections];
}

- (void)removeFontDescriptor:(id)descriptor fromCollection:(id)collection
{
    if (descriptor != nil) [self removeFontDescriptors:@[descriptor] fromCollection:collection];
}

- (void)saveFontCollection:(id)collection
{
    if ([collection isKindOfClass:[NSString class]])
        [self _persistFontCollections];
}
- (void)saveFontCollection:(id)collection withName:(id)name
{
    NSArray *descriptors = [self fontDescriptorsInCollection:collection];
    if ([name isKindOfClass:[NSString class]] && [name length] > 0 && ![name isEqual:collection]) {
        NSMutableDictionary *collections = [self _mutableFontCollections];
        NSString *existing = nil;
        for (NSString *candidate in collections)
            if ([candidate caseInsensitiveCompare:name] == NSOrderedSame) { existing = candidate; break; }
        collections[existing ?: NSFontManagerCollectionKey(name)] = [descriptors mutableCopy];
        [self _persistFontCollections];
    }
}
- (void)noteFontCollectionsChanged { [self _persistFontCollections]; }

- (void)addFontTrait:(unsigned long long)trait
{
    if (_fmFlags.disabled) return;
    _actionOrigin = @(trait);
    _fmFlags.senderTagMode = 1;
    @try {
        [self sendAction];
    } @finally {
        _fmFlags.senderTagMode = 0;
        _actionOrigin = nil;
    }
}

- (void)removeFontTrait:(unsigned long long)trait
{
    if (_fmFlags.disabled) return;
    _actionOrigin = @(trait);
    _fmFlags.senderTagMode = 2;
    @try {
        [self sendAction];
    } @finally {
        _fmFlags.senderTagMode = 0;
        _actionOrigin = nil;
    }
}

- (void)modifyFont:(id)sender
{
    if (_fmFlags.disabled || _selFont == nil) return;
    [self sendAction];
    (void)sender;
}

- (void)modifyFontTrait:(id)sender
{
    [self modifyFont:sender];
}

- (void)modifyFontViaPanel:(id)sender
{
    (void)sender;
    [self orderFrontFontPanel:self];
}

- (void)orderFrontFontPanel:(id)sender
{
    NSFontPanel *panel = [self fontPanel:YES];
    if (panel == nil) return;
    _panel = panel;
    [panel setPanelFont:_selFont isMultiple:self.isMultiple];
    [panel orderFront:sender];
}

- (NSFontPanel *)fontPanel:(BOOL)create
{
    if (_panel != nil || !create) return _panel;
    _panel = [NSFontPanel sharedFontPanel];
    return _panel;
}

- (void)toggleFontPanelShown:(id)sender
{
    NSFontPanel *panel = [self fontPanel:YES];
    if ([panel isVisible]) [panel orderOut:sender];
    else [self orderFrontFontPanel:sender];
}

- (unsigned long long)currentFontAction
{
    if (_actionOrigin == nil) return 0;
    if (_fmFlags.senderTagMode == 1) return 2;
    if (_fmFlags.senderTagMode == 2) return 3;
    return 1;
}

- (BOOL)worksWhenModal { return YES; }

- (id)convertAttributes:(id)attributes
{
    if (![attributes isKindOfClass:[NSDictionary class]]) return attributes;
    NSMutableDictionary *converted = [attributes mutableCopy];
    id font = converted[@"NSFont"];
    if (font == nil) font = converted[@"NSFontAttributeName"];
    if (font != nil) {
        NSFont *replacement = [self convertFont:font];
        if (replacement != nil) {
            if (converted[@"NSFont"] != nil) converted[@"NSFont"] = replacement;
            if (converted[@"NSFontAttributeName"] != nil)
                converted[@"NSFontAttributeName"] = replacement;
        }
    }
    return [converted copy];
}

- (id)displayNameForCollectionWithName:(id)name
{
    return [name isKindOfClass:[NSString class]] ? name : nil;
}

- (id)fontMenu:(BOOL)create
{
    (void)create;
    // TODO: Build the font menu from live collection and menu-item state.
    return nil;
}

- (id)localizedNameForFamily:(id)family face:(id)face
{
    if ([face isKindOfClass:[NSString class]] && [face length] != 0) return face;
    return [family isKindOfClass:[NSString class]] ? family : nil;
}

- (void)noteFontFavoritesChanged
{
    [self noteFontCollectionsChanged];
}

- (void)orderFrontFontOptionsPanel:(id)sender
{
    (void)sender;
    // TODO: Implement the separate font-options panel UI.
}

- (void)orderFrontStylesPanel:(id)sender
{
    (void)sender;
    // TODO: Implement the separate styles panel UI.
}

- (void)setSelectedAttributes:(id)attributes isMultiple:(BOOL)multiple
{
    id font = [attributes isKindOfClass:[NSDictionary class]]
        ? attributes[@"NSFont"] : nil;
    [self setSelectedFont:font isMultiple:multiple];
}

- (void)setSelectedAttributes:(id)attributes isMultiple:(BOOL)multiple
                   inTextView:(id)view
{
    (void)view;
    [self setSelectedAttributes:attributes isMultiple:multiple];
}

- (BOOL)validateMenuItem:(id)item
{
    SEL action = [item respondsToSelector:@selector(action)] ? [item action] : NULL;
    return action == NULL || [self isEnabled];
}

- (BOOL)validateUserInterfaceItem:(id)item
{
    return [self validateMenuItem:item];
}

- (NSArray *)availableFonts
{
    @synchronized(NSFontManagerFontNamesLock) {
        if (NSFontManagerFontNames == nil) {
            NSFontManagerFontNames = NSFontManagerCopyFontNames();
        }
        return NSFontManagerFontNames;
    }
}
- (NSArray *)availableFontFamilies
{
    @synchronized(NSFontManagerFontNamesLock) {
        if (NSFontManagerFamilyNames == nil) {
            NSFontManagerFamilyNames = NSFontManagerCopyFamilyNames();
        }
        return NSFontManagerFamilyNames;
    }
}

- (NSArray *)availableMembersOfFontFamily:(NSString *)family
{
    if (family == nil || ![family isKindOfClass:[NSString class]] || family.length == 0) {
        return @[];
    }

    CFStringRef familyName = (__bridge CFStringRef)family;
    const void *keys[] = { kCTFontFamilyNameAttribute };
    const void *values[] = { familyName };
    CFDictionaryRef attributes = CFDictionaryCreate(kCFAllocatorDefault, keys, values, 1,
        &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    if (attributes == NULL) {
        return @[];
    }
    CTFontDescriptorRef query = CTFontDescriptorCreateWithAttributes(attributes);
    CFRelease(attributes);
    if (query == NULL) {
        return @[];
    }

    CFArrayRef descriptors = CTFontDescriptorCreateMatchingFontDescriptors(query, NULL);
    CFRelease(query);
    if (descriptors == NULL) {
        return @[];
    }

    NSMutableSet *members = [NSMutableSet set];
    CFIndex count = CFArrayGetCount(descriptors);
    for (CFIndex index = 0; index < count; index++) {
        CTFontDescriptorRef descriptor = (CTFontDescriptorRef)CFArrayGetValueAtIndex(descriptors, index);
        CFStringRef postScriptName = (CFStringRef)CTFontDescriptorCopyAttribute(
            descriptor, kCTFontNameAttribute);
        if (postScriptName != NULL) {
            [members addObject:(__bridge NSString *)postScriptName];
            CFRelease(postScriptName);
        }
    }
    CFRelease(descriptors);
    return [[members allObjects] sortedArrayUsingSelector:@selector(compare:)];
}

- (long long)weightOfFont:(NSFont *)font
{
    if (font == nil || ![font respondsToSelector:@selector(fontDescriptor)]) {
        return 0;
    }

    id descriptor = [font fontDescriptor];
    if (![descriptor respondsToSelector:@selector(fontAttributes)]) {
        return 0;
    }
    NSDictionary *attributes = ((id (*)(id, SEL))objc_msgSend)(descriptor, @selector(fontAttributes));
    id traits = [attributes objectForKey:(__bridge NSString *)kCTFontTraitsAttribute];
    if (![traits respondsToSelector:@selector(objectForKey:)]) {
        return 0;
    }
    id weight = [traits objectForKey:(__bridge NSString *)kCTFontWeightTrait];
    if (![weight respondsToSelector:@selector(doubleValue)]) {
        return 0;
    }
    double normalized = [weight doubleValue];
    if (!isfinite(normalized)) {
        return 0;
    }
    /* NSFontManager weights use the conventional 0–14 scale; CoreText uses -1…1. */
    double scaled = (fmax(-1.0, fmin(1.0, normalized)) + 1.0) * 7.0;
    return (long long)llround(scaled);
}

- (unsigned long long)traitsOfFont:(NSFont *)font
{
    if (font == nil) {
        return 0;
    }
    if (![font respondsToSelector:@selector(fontDescriptor)]) {
        return 0;
    }
    id descriptor = [font fontDescriptor];
    if (![descriptor respondsToSelector:@selector(fontAttributes)]) {
        return 0;
    }
    NSDictionary *attributes = ((id (*)(id, SEL))objc_msgSend)(descriptor, @selector(fontAttributes));
    id symbolic = [attributes objectForKey:(__bridge NSString *)kCTFontSymbolicTrait];
    unsigned long long traits = [symbolic respondsToSelector:@selector(unsignedLongLongValue)]
        ? [symbolic unsignedLongLongValue] : 0;
    if ((traits & 2ULL) == 0) {
        long long weight = [self weightOfFont:font];
        traits |= ((unsigned long long)(unsigned char)weight) << 16;
    }
    return traits;
}

- (NSFont *)fontWithFamily:(NSString *)family traits:(unsigned long long)traits weight:(long long)weight size:(double)size
{
    if (family == nil || !isfinite(size) || !(size > 0.0) ||
        ![family isKindOfClass:[NSString class]]) {
        return nil;
    }
    if (![NSFont instancesRespondToSelector:@selector(fontWithName:size:)]) {
        return nil;
    }
    NSArray *names = [self availableFonts];
    NSString *bestName = nil;
    long long bestScore = LLONG_MAX;
    for (id candidate in names) {
        if (![candidate isKindOfClass:[NSString class]]) {
            continue;
        }
        CTFontRef ctFont = CTFontCreateWithName((__bridge CFStringRef)candidate, (CGFloat)size, NULL);
        if (ctFont == NULL) {
            continue;
        }
        CFStringRef candidateFamily = CTFontCopyFamilyName(ctFont);
        CTFontSymbolicTraits candidateTraits = CTFontGetSymbolicTraits(ctFont);
        CFRelease(ctFont);
        BOOL familyMatches = candidateFamily != NULL &&
            [(__bridge NSString *)candidateFamily caseInsensitiveCompare:family] == NSOrderedSame;
        if (candidateFamily != NULL) {
            CFRelease(candidateFamily);
        }
        unsigned long long styleMask = kCTFontBoldTrait | kCTFontItalicTrait |
                                       kCTFontMonoSpaceTrait | kCTFontCondensedTrait |
                                       kCTFontExpandedTrait | kCTFontVerticalTrait;
        if (!familyMatches || (((unsigned long long)candidateTraits & styleMask & traits) !=
                               (traits & styleMask))) {
            continue;
        }
        NSFont *candidateFont = ((id (*)(id, SEL, id, double))objc_msgSend)(
            NSFont.class, @selector(fontWithName:size:), candidate, size);
        long long candidateWeight = [self weightOfFont:candidateFont];
        long long distance = NSFontManagerWeightDistance(candidateWeight, weight);
        if (bestName == nil || distance < bestScore) {
            bestName = candidate;
            bestScore = distance;
        }
    }
    return bestName == nil ? nil :
        ((id (*)(id, SEL, id, double))objc_msgSend)(NSFont.class, @selector(fontWithName:size:), bestName, size);
}

- (BOOL)sendAction
{
    if (![self isEnabled] || _action == NULL) {
        return NO;
    }
    id target = _target;
    if (target == nil) {
        target = [_delegate respondsToSelector:_action] ? _delegate : nil;
    }
    if (target == nil || ![target respondsToSelector:_action]) {
        return NO;
    }
    IMP implementation = [target methodForSelector:_action];
    ((void (*)(id, SEL, id))implementation)(target, _action, self);
    return YES;
}

@end
