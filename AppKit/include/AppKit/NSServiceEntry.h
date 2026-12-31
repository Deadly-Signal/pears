// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSSet.h>
#import <Foundation/NSString.h>
#import <AppKit/NSKeyboardShortcut.h>
@interface _NSServiceEntry : NSObject <NSCopying> {
@private
    NSString *menuItemTitle; NSSet *_availablePresentationModes; NSSet *_defaultPresentationModes; NSSet *_presentationModes;
    NSString *_iconName; NSString *_backgroundColorName; NSString *bundleIdentifier; NSString *bundlePath; NSString *executablePath;
    NSString *originalTitle; NSString *defaultTitle; NSString *localizedTitleWithoutSubstitutions;
    NSKeyboardShortcut *defaultKeyboardShortcut; NSKeyboardShortcut *keyboardShortcut;
    NSString *message; NSString *filter; NSString *portName; NSArray *sendPasteboardTypes; NSArray *sendFileTypes;
    NSArray *returnTypes; NSString *userData; NSArray *languages; id _backingShortcut; _NSServiceEntry *_originalEntry;
    NSArray *_serviceFilters; NSString *localizedServiceDescription; float timeout; unsigned char uuid[16];
    struct { unsigned int track:1; unsigned int hadServiceFilterInPlist:1; unsigned int isSpellChecker:1; unsigned int filterRequireFilePath:1; unsigned int isWorkflow:1; unsigned int showApplicationNameWithMenuItemTitle:1; unsigned int serviceCategory:5; unsigned int checkedServiceDescription:1; unsigned int restricted:1; unsigned int shouldActivateForServiceRequest:2; unsigned int reserved:18; } _flags;
}
@property (readonly) NSString *title;
@property (readonly) NSString *localizedTitle;
@property (readonly) NSString *bundlePath;
@property (readonly) NSString *bundleIdentifier;
@property (copy) NSSet *presentationModes;
@property (copy) NSKeyboardShortcut *keyboardShortcut;
@property (readonly) NSArray *sendFileTypes;
@property (readonly) NSArray *returnTypes;
@property (readonly) BOOL isWorkflow;
@property (readonly) BOOL isRestricted;
@property BOOL isAvailableInContextMenu;
@property BOOL isAvailableInServicesMenu;
- (NSArray *)combinedSendTypes;
- (NSString *)qualifiedServiceMessage;
- (NSString *)keyEquivalent;
- (void)setKeyEquivalent:(NSString *)value;
@end
