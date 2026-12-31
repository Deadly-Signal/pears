// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/Foundation.h>
#import <Foundation/NSGeometry.h>
@class NSView, NSCell;

@interface NSToolTip : NSObject {
@private
    long long trackingNum;
    NSView *view;
    id owner;
    struct { unsigned int ownerIsDisplayDelegate:1; unsigned int fadesOutWhenInactive:1; unsigned int isExpansionToolTip:1; unsigned int reserved:29; } ttFlags;
    NSCell *_cell;
    NSString *_string;
    NSDictionary *_dataDictionary;
    void *_weakData;
    CGRect _trackingRect;
}
@property(nonatomic) void *data;
@property(copy, nonatomic) NSString *string;
@property(nonatomic) long long trackingNum;
@property(readonly, nonatomic) NSView *view;
@property(readonly, nonatomic) NSCell *cell;
@property(readonly, nonatomic) id owner;
@property(readonly, nonatomic) CGRect trackingRect;
@property(nonatomic) signed char ownerIsDisplayDelegate;
@property(readonly, nonatomic) signed char fadesOutWhenInactive;
- (id)initWithView:(NSView *)view cell:(NSCell *)cell owner:(id)owner ownerIsDisplayDelegate:(signed char)delegate data:(void *)data trackingRect:(CGRect)rect string:(NSString *)string;
- (signed char)isExpansionToolTip;
@end
