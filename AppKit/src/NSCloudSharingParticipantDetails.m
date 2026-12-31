// SPDX-License-Identifier: MIT
#import <AppKit/NSCloudSharingParticipantDetails.h>
#import <Foundation/NSCoder.h>

@implementation _NSCloudSharingParticipantDetails
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)initWithParticipant:(id)participant detailText:(NSString *)text
{
    self = [super init];
    if (self) { _participant = participant; _detailText = [text copy]; }
    return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder
{
    id participant = [coder decodeObjectForKey:@"participant"];
    NSString *text = [coder decodeObjectOfClass:[NSString class] forKey:@"detailText"];
    self = [self initWithParticipant:participant detailText:text];
    if (self) _participantColor = [coder decodeObjectForKey:@"participantColor"];
    return self;
}
- (void)encodeWithCoder:(NSCoder *)coder
{
    [coder encodeObject:_participant forKey:@"participant"];
    [coder encodeObject:_detailText forKey:@"detailText"];
    [coder encodeObject:_participantColor forKey:@"participantColor"];
}
- (id)participant { return _participant; }
- (NSString *)detailText { return _detailText; }
- (NSColor *)participantColor { return _participantColor; }
- (void)setParticipantColor:(NSColor *)color { _participantColor = color; }
@end
