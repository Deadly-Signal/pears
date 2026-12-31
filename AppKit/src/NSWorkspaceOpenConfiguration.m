// SPDX-License-Identifier: MIT
#import <AppKit/NSWorkspaceOpenConfiguration.h>
#import <Foundation/NSAppleEventDescriptor.h>
#import <Foundation/NSCoder.h>

@implementation NSWorkspaceOpenConfiguration
+ (instancetype)configuration {
    return [[self alloc] init];
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _promptsUserIfNeeded = 1;
        _addsToRecentItems = 1;
        _activates = 1;
        _allowsRunningApplicationSubstitution = 1;
    }
    return self;
}

- (signed char)promptsUserIfNeeded { return _promptsUserIfNeeded; }
- (void)setPromptsUserIfNeeded:(signed char)value { _promptsUserIfNeeded = value != 0; }
- (signed char)addsToRecentItems { return _addsToRecentItems; }
- (void)setAddsToRecentItems:(signed char)value { _addsToRecentItems = value != 0; }
- (signed char)activates { return _activates; }
- (void)setActivates:(signed char)value { _activates = value != 0; }
- (signed char)hides { return _hides; }
- (void)setHides:(signed char)value { _hides = value != 0; }
- (signed char)hidesOthers { return _hidesOthers; }
- (void)setHidesOthers:(signed char)value { _hidesOthers = value != 0; }
- (signed char)isForPrinting { return _forPrinting; }
- (void)setForPrinting:(signed char)value { _forPrinting = value != 0; }
- (signed char)createsNewApplicationInstance { return _createsNewApplicationInstance; }
- (void)setCreatesNewApplicationInstance:(signed char)value {
    _createsNewApplicationInstance = value != 0;
}
- (signed char)allowsRunningApplicationSubstitution {
    return _allowsRunningApplicationSubstitution;
}
- (void)setAllowsRunningApplicationSubstitution:(signed char)value {
    _allowsRunningApplicationSubstitution = value != 0;
}
- (NSArray *)arguments { return _arguments; }
- (void)setArguments:(NSArray *)value {
    if (_arguments != value) _arguments = [value copy];
}
- (NSDictionary *)environment { return _environment; }
- (void)setEnvironment:(NSDictionary *)value {
    if (_environment != value) _environment = [value copy];
}
- (NSAppleEventDescriptor *)appleEvent { return _appleEvent; }
- (void)setAppleEvent:(NSAppleEventDescriptor *)value {
    if (_appleEvent != value) _appleEvent = value;
}
- (int)architecture { return _architecture; }
- (void)setArchitecture:(int)value { _architecture = value; }
- (signed char)requiresUniversalLinks { return _requiresUniversalLinks; }
- (void)setRequiresUniversalLinks:(signed char)value { _requiresUniversalLinks = value != 0; }
- (NSDictionary *)_additionalLSOpenOptions { return _additionalLSOpenOptions; }
- (void)_setAdditionalLSOpenOptions:(NSDictionary *)value {
    if (_additionalLSOpenOptions != value) _additionalLSOpenOptions = [value copy];
}

- (id)copyWithZone:(NSZone *)zone {
    (void)zone;
    NSWorkspaceOpenConfiguration *copy = [[[self class] alloc] init];
    copy.promptsUserIfNeeded = _promptsUserIfNeeded;
    copy.addsToRecentItems = _addsToRecentItems;
    copy.activates = _activates;
    copy.hides = _hides;
    copy.hidesOthers = _hidesOthers;
    copy.forPrinting = _forPrinting;
    copy.createsNewApplicationInstance = _createsNewApplicationInstance;
    copy.allowsRunningApplicationSubstitution = _allowsRunningApplicationSubstitution;
    copy.requiresUniversalLinks = _requiresUniversalLinks;
    copy.architecture = _architecture;
    copy.arguments = _arguments;
    copy.environment = _environment;
    copy.appleEvent = _appleEvent;
    copy._additionalLSOpenOptions = _additionalLSOpenOptions;
    return copy;
}

- (BOOL)isEqual:(id)object {
    if (object == self) return YES;
    if (![object isKindOfClass:[NSWorkspaceOpenConfiguration class]]) return NO;
    NSWorkspaceOpenConfiguration *other = object;
    return _promptsUserIfNeeded == other->_promptsUserIfNeeded
        && _addsToRecentItems == other->_addsToRecentItems
        && _activates == other->_activates && _hides == other->_hides
        && _hidesOthers == other->_hidesOthers && _forPrinting == other->_forPrinting
        && _createsNewApplicationInstance == other->_createsNewApplicationInstance
        && _allowsRunningApplicationSubstitution == other->_allowsRunningApplicationSubstitution
        && _requiresUniversalLinks == other->_requiresUniversalLinks
        && _architecture == other->_architecture
        && ((_arguments == other->_arguments) || [_arguments isEqual:other->_arguments])
        && ((_environment == other->_environment) || [_environment isEqual:other->_environment])
        && ((_appleEvent == other->_appleEvent) || [_appleEvent isEqual:other->_appleEvent])
        && ((_additionalLSOpenOptions == other->_additionalLSOpenOptions)
            || [_additionalLSOpenOptions isEqual:other->_additionalLSOpenOptions]);
}

- (NSUInteger)hash {
    return (NSUInteger)_architecture ^ (NSUInteger)_promptsUserIfNeeded
        ^ (NSUInteger)_addsToRecentItems << 1 ^ (NSUInteger)_activates << 2
        ^ [_arguments hash] ^ [_environment hash] ^ [_appleEvent hash];
}

- (void)encodeWithCoder:(NSCoder *)coder {
    [coder encodeBool:_promptsUserIfNeeded forKey:@"promptsUserIfNeeded"];
    [coder encodeBool:_addsToRecentItems forKey:@"addsToRecentItems"];
    [coder encodeBool:_activates forKey:@"activates"];
    [coder encodeBool:_hides forKey:@"hides"];
    [coder encodeBool:_hidesOthers forKey:@"hidesOthers"];
    [coder encodeBool:_forPrinting forKey:@"forPrinting"];
    [coder encodeBool:_createsNewApplicationInstance forKey:@"createsNewApplicationInstance"];
    [coder encodeBool:_allowsRunningApplicationSubstitution forKey:@"allowsRunningApplicationSubstitution"];
    [coder encodeBool:_requiresUniversalLinks forKey:@"requiresUniversalLinks"];
    [coder encodeInteger:_architecture forKey:@"architecture"];
    [coder encodeObject:_arguments forKey:@"arguments"];
    [coder encodeObject:_environment forKey:@"environment"];
    [coder encodeObject:_appleEvent forKey:@"appleEvent"];
    [coder encodeObject:_additionalLSOpenOptions forKey:@"additionalLSOpenOptions"];
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [self init];
    if (self) {
        _promptsUserIfNeeded = [coder decodeBoolForKey:@"promptsUserIfNeeded"];
        _addsToRecentItems = [coder decodeBoolForKey:@"addsToRecentItems"];
        _activates = [coder decodeBoolForKey:@"activates"];
        _hides = [coder decodeBoolForKey:@"hides"];
        _hidesOthers = [coder decodeBoolForKey:@"hidesOthers"];
        _forPrinting = [coder decodeBoolForKey:@"forPrinting"];
        _createsNewApplicationInstance = [coder decodeBoolForKey:@"createsNewApplicationInstance"];
        _allowsRunningApplicationSubstitution = [coder decodeBoolForKey:@"allowsRunningApplicationSubstitution"];
        _requiresUniversalLinks = [coder decodeBoolForKey:@"requiresUniversalLinks"];
        _architecture = (int)[coder decodeIntegerForKey:@"architecture"];
        self.arguments = [coder decodeObjectForKey:@"arguments"];
        self.environment = [coder decodeObjectForKey:@"environment"];
        self.appleEvent = [coder decodeObjectForKey:@"appleEvent"];
        self._additionalLSOpenOptions = [coder decodeObjectForKey:@"additionalLSOpenOptions"];
    }
    return self;
}
@end
