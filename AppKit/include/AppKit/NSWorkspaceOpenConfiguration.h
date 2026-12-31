// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>

@class NSAppleEventDescriptor;

@interface NSWorkspaceOpenConfiguration : NSObject <NSCopying, NSCoding> {
@private
    signed char _promptsUserIfNeeded;
    signed char _addsToRecentItems;
    signed char _activates;
    signed char _hides;
    signed char _hidesOthers;
    signed char _forPrinting;
    signed char _createsNewApplicationInstance;
    signed char _allowsRunningApplicationSubstitution;
    signed char _requiresUniversalLinks;
    int _architecture;
    NSArray *_arguments;
    NSDictionary *_environment;
    NSAppleEventDescriptor *_appleEvent;
    NSDictionary *_additionalLSOpenOptions;
}

+ (instancetype)configuration;
@property signed char promptsUserIfNeeded;
@property signed char addsToRecentItems;
@property signed char activates;
@property signed char hides;
@property signed char hidesOthers;
@property (getter=isForPrinting) signed char forPrinting;
@property signed char createsNewApplicationInstance;
@property signed char allowsRunningApplicationSubstitution;
@property (copy) NSArray *arguments;
@property (copy) NSDictionary *environment;
@property (retain) NSAppleEventDescriptor *appleEvent;
@property int architecture;
@property signed char requiresUniversalLinks;
@property (copy, setter=_setAdditionalLSOpenOptions:) NSDictionary *_additionalLSOpenOptions;
@end
