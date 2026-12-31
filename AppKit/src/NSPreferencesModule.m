// SPDX-License-Identifier: MIT
#import <AppKit/NSPreferences.h>
#import <AppKit/NSView.h>
#import <objc/runtime.h>

static char PearsPreferencesModuleInstanceKey;
static char PearsPreferencesModuleTitleKey;

@implementation NSPreferencesModule
+ (instancetype)sharedInstance
{
    @synchronized(self) {
        id value = objc_getAssociatedObject(self, &PearsPreferencesModuleInstanceKey);
        if (value == nil) {
            value = [[self alloc] init];
            objc_setAssociatedObject(self, &PearsPreferencesModuleInstanceKey, value, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        return value;
    }
}
- (instancetype)init
{
    self = [super init];
    if (self != nil) {
        _minSize = NSMakeSize(0.0, 0.0);
        _reserved = NULL;
    }
    return self;
}
- (NSView *)preferencesView { return _preferencesView; }
- (void)setPreferencesView:(NSView *)view { _preferencesView = view; }
- (NSSize)minSize { return _minSize; }
- (void)setMinSize:(NSSize)size { _minSize = size; }
- (BOOL)hasChangesPending { return _hasChanges != 0; }
- (BOOL)isResizable { return NO; }
- (BOOL)moduleCanBeRemoved { return NO; }
- (BOOL)preferencesWindowShouldClose { return YES; }
- (NSString *)helpAnchor { return nil; }
- (NSString *)helpBook { return nil; }
- (NSString *)preferencesNibName { return nil; }
- (NSString *)titleForIdentifier:(NSString *)identifier
{
    return objc_getAssociatedObject(self, &PearsPreferencesModuleTitleKey) ?: identifier;
}
- (id)imageForPreferenceNamed:(NSString *)name { (void)name; return nil; }
- (NSView *)viewForPreferenceNamed:(NSString *)name { (void)name; return self.preferencesView; }
- (void)willBeDisplayed {}
- (void)didChange { _hasChanges = 1; }
- (void)saveChanges { _hasChanges = 0; }
- (void)initializeFromDefaults { _hasChanges = 0; }
- (void)moduleWasInstalled {}
- (void)moduleWillBeRemoved {}
@end
