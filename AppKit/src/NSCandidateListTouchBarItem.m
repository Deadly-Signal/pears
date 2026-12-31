// SPDX-License-Identifier: MIT
#import <AppKit/NSTouchBar.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>
static char PBCandidates, PBCandidateClient, PBCandidateDelegate, PBCandidateFormatter;
@implementation NSCandidateListTouchBarItem
- (id)candidateListViewController { return _candidateViewController; }
- (id)client { return objc_getAssociatedObject(self, &PBCandidateClient); }
- (void)setClient:(id)v { objc_setAssociatedObject(self, &PBCandidateClient, v, OBJC_ASSOCIATION_ASSIGN); }
- (id<NSCandidateListTouchBarItemDelegate>)delegate { return objc_getAssociatedObject(self, &PBCandidateDelegate); }
- (void)setDelegate:(id<NSCandidateListTouchBarItemDelegate>)v { objc_setAssociatedObject(self, &PBCandidateDelegate, v, OBJC_ASSOCIATION_ASSIGN); }
- (BOOL)isCollapsed { return _clfbiFlags._collapsed; }
- (void)setCollapsed:(BOOL)v { _clfbiFlags._collapsed = v; }
- (BOOL)allowsCollapsing { return _clfbiFlags._allowsIM; }
- (void)setAllowsCollapsing:(BOOL)v { _clfbiFlags._allowsIM = v; }
- (BOOL)allowsTextInputContextCandidates { return _clfbiFlags._isTextCompletionItem; }
- (void)setAllowsTextInputContextCandidates:(BOOL)v { _clfbiFlags._isTextCompletionItem = v; }
- (BOOL)isCandidateListVisible { return [[self candidates] count] != 0 && !self.collapsed; }
- (NSArray *)candidates { return objc_getAssociatedObject(self, &PBCandidates) ?: @[]; }
- (void)setCandidates:(NSArray *)v forSelectedRange:(NSRange)range inString:(NSString *)string {
    // TODO: Bridge candidate updates to the text-input candidate controller.
    (void)range; (void)string; objc_setAssociatedObject(self, &PBCandidates, [v copy], OBJC_ASSOCIATION_RETAIN_NONATOMIC);
}
- (id)attributedStringForCandidate { return objc_getAssociatedObject(self, &PBCandidateFormatter); }
- (void)setAttributedStringForCandidate:(id)v { objc_setAssociatedObject(self, &PBCandidateFormatter, v, OBJC_ASSOCIATION_COPY_NONATOMIC); }
- (NSString *)customizationLabel { return _customizationLabel ?: self.identifier; }
- (void)setCustomizationLabel:(NSString *)v { _customizationLabel = [v copy]; }
@end
