// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSView.h>
#import <Foundation/NSCoder.h>

@interface NSCustomView : NSView <NSCoding> {
@private
    NSString *className;
    NSView *view;
    id extension;
    unsigned int hasEncodedClipsToBounds:1;
}
@property (copy) NSString *className;
- (id)nibInstantiateWithObjectInstantiator:(id)instantiator;
@end
