// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
@class NSStatusItem;
@interface NSPrivacyIndicatorView : NSView {
@private
    NSStatusItem *_indicatedStatusItem;
    long long _type;
    id _delegate;
    double _requiredWidth;
}
@property double requiredWidth;
@property (nonatomic, weak) id delegate;
@property long long type;
@end
