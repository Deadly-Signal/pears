// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
@class NSColor;
@interface _NSCloudSharingParticipantDetails : NSObject <NSSecureCoding> {
@private
    id _participant;
    NSString *_detailText;
    NSColor *_participantColor;
}
@property (readonly) id participant;
@property (readonly, copy) NSString *detailText;
@property (copy) NSColor *participantColor;
- (instancetype)initWithParticipant:(id)participant detailText:(NSString *)text;
@end
