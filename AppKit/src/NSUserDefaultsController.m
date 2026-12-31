// SPDX-License-Identifier: MIT
#import <AppKit/NSController.h>
#import <Foundation/NSUserDefaults.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSNumber.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

static char PearsDefaultsValuesProxyKey;
static NSUserDefaultsController *PearsSharedDefaultsController;

@interface PearsDefaultsValuesProxy : NSObject
@property (nonatomic, weak) NSUserDefaultsController *controller;
@end

@interface NSUserDefaultsController (PearsDefaultsPrivate)
- (void)_setSingleValue:(id)value forKey:(NSString *)key;
@end

@implementation PearsDefaultsValuesProxy
- (id)valueForKey:(NSString *)key
{
    NSUserDefaultsController *controller = self.controller;
    if (controller == nil)
        return nil;
    id value = [controller.defaults objectForKey:key];
    if (value == nil)
        value = controller.initialValues[key];
    return value;
}
- (void)setValue:(id)value forKey:(NSString *)key
{
    if (self.controller != nil)
        [self.controller _setSingleValue:value forKey:key];
}
@end

@implementation NSUserDefaultsController
// TODO: Forward external defaults notifications and registration-domain writes
// when NSUserDefaults exposes those domains and observation semantics locally.
+ (instancetype)sharedUserDefaultsController
{
    @synchronized(self) {
        if (PearsSharedDefaultsController == nil) {
            PearsSharedDefaultsController = [[self alloc] initWithDefaults:
                [NSUserDefaults standardUserDefaults] initialValues:nil];
            PearsSharedDefaultsController->_userDefaultsControllerFlags._sharedInstance = 1;
        }
        return PearsSharedDefaultsController;
    }
}
- (instancetype)init { return [self initWithDefaults:[NSUserDefaults standardUserDefaults] initialValues:nil]; }
- (instancetype)initWithDefaults:(NSUserDefaults *)defaults initialValues:(NSDictionary *)values
{
    self = [super init];
    if (self != nil) {
        _defaults = defaults ?: [NSUserDefaults standardUserDefaults];
        _initialValues = [values copy] ?: @{};
        _valueBuffer = [NSMutableDictionary dictionary];
    }
    return self;
}
- (NSUserDefaults *)defaults { return _defaults; }
- (NSDictionary *)initialValues { return _initialValues ?: @{}; }
- (void)setInitialValues:(NSDictionary *)values { _initialValues = [values copy] ?: @{}; }
- (BOOL)appliesImmediately { return _userDefaultsControllerFlags._appliesImmediately; }
- (void)setAppliesImmediately:(BOOL)value
{
    _userDefaultsControllerFlags._appliesImmediately = value;
    if (value)
        [self _applyAllValuesFromValueBuffer];
}
- (BOOL)hasUnappliedChanges { return _valueBuffer.count != 0; }
- (id)values
{
    PearsDefaultsValuesProxy *proxy = objc_getAssociatedObject(self, &PearsDefaultsValuesProxyKey);
    if (proxy == nil) {
        proxy = [PearsDefaultsValuesProxy new];
        proxy.controller = self;
        objc_setAssociatedObject(self, &PearsDefaultsValuesProxyKey, proxy,
                                 OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    return proxy;
}
- (id)_singleValueForKey:(NSString *)key
{
    id buffered = _valueBuffer[key];
    return buffered == nil ? [_defaults objectForKey:key] ?: _initialValues[key] : buffered;
}
- (void)_setSingleValue:(id)value forKey:(NSString *)key
{
    if (![key isKindOfClass:[NSString class]])
        return;
    if (_userDefaultsControllerFlags._appliesImmediately) {
        if (value == nil)
            [_defaults removeObjectForKey:key];
        else
            [_defaults setObject:value forKey:key];
        [_valueBuffer removeObjectForKey:key];
    } else if (value == nil) {
        [_valueBuffer removeObjectForKey:key];
    } else {
        _valueBuffer[key] = value;
    }
}
- (void)_applyAllValuesFromValueBuffer
{
    for (NSString *key in [_valueBuffer allKeys])
        [_defaults setObject:_valueBuffer[key] forKey:key];
    [_valueBuffer removeAllObjects];
}
- (void)save:(id)sender { (void)sender; [self _applyAllValuesFromValueBuffer]; }
- (void)revert:(id)sender { (void)sender; [_valueBuffer removeAllObjects]; }
- (void)revertToInitialValues:(id)sender
{
    (void)sender;
    [_valueBuffer removeAllObjects];
    for (id key in _initialValues) {
        id value = _initialValues[key];
        if (value == nil)
            [_defaults removeObjectForKey:key];
        else
            [_defaults setObject:value forKey:key];
    }
}
@end
