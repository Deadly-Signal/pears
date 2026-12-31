// SPDX-License-Identifier: MIT
#import <AppKit/NSWindowSharingSessionHostButton.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

static const void *PearsSharingDelegateKey = &PearsSharingDelegateKey;
static const void *PearsSharingHoverKey = &PearsSharingHoverKey;
static const void *PearsSharingRecordingKey = &PearsSharingRecordingKey;

@implementation NSWindowSharingSessionHostButton
- (id)delegate { return objc_getAssociatedObject(self, PearsSharingDelegateKey); }
- (void)setDelegate:(id)delegate { objc_setAssociatedObject(self, PearsSharingDelegateKey, delegate, OBJC_ASSOCIATION_ASSIGN); }
- (BOOL)acceptsHover { return [objc_getAssociatedObject(self, PearsSharingHoverKey) boolValue]; }
- (void)setAcceptsHover:(BOOL)value { objc_setAssociatedObject(self, PearsSharingHoverKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (BOOL)recordingStyle { return [objc_getAssociatedObject(self, PearsSharingRecordingKey) boolValue]; }
- (void)setRecordingStyle:(BOOL)value { objc_setAssociatedObject(self, PearsSharingRecordingKey, @(value), OBJC_ASSOCIATION_RETAIN_NONATOMIC); }
- (id)accessibilityTitle { return self.title; }
- (void)closeMenu
{
    // TODO: Close the popup when the private sharing menu/cell implementation
    // exists; there is no owned menu object to close in this fallback.
}
@end
