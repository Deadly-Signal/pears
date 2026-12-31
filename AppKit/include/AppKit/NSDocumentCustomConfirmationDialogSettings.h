// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSArray.h>

@interface NSDocumentCustomConfirmationDialogSettings : NSObject {
@private
    NSString *title;       // Tahoe x86-64: 0x8
    NSString *explanation; // Tahoe x86-64: 0x18
    NSArray *buttons;      // Tahoe x86-64: 0x28
}
- (void)setTitle:(NSString *)title;
- (NSString *)title;
- (void)setExplanation:(NSString *)explanation;
- (NSString *)explanation;
- (void)addButtonWithTitle:(NSString *)title action:(void (^)(void))action;
- (NSArray *)buttons;
@end
