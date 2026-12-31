// SPDX-License-Identifier: MIT
#import <Foundation/NSObject.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSError.h>
#import <Foundation/NSString.h>
#import <Foundation/NSRange.h>
#import <Foundation/NSSet.h>
@interface _NSMenuContext : NSObject {
@private
    id _requestor; NSArray *_sendTypes; NSMutableArray *_requestorInfos; NSArray *_fileURLsToCheck;
    NSSet *_preloadedUTIsOfFileURLsToCheck; NSError *_errorLoadingUTIs; NSString *_stringToCheck;
    NSRange _rangeOfStringToCheck; NSAttributedString *_attrStringToCheck; NSRange _rangeOfAttrStringToCheck;
    NSArray *_carbonCopyUTIs; NSArray *_carbonPasteUTIs; unsigned long long _duplicateServicesMask;
    NSString *_presentationMode; unsigned long long _source;
    struct { unsigned int requiresSelection:1; unsigned int inspectsSelectionText:1; unsigned int allowsAllWhitespaceText:1; unsigned int checkedForString:1; unsigned int checkedForAttrString:1; unsigned int checkedForURLs:1; unsigned int checkedForWhitespace:1; unsigned int isAllWhitespace:1; unsigned int reserved:24; } _flags;
}
@property unsigned long long duplicateServicesMask;
@property BOOL allowsAllWhitespaceText;
@property BOOL inspectsSelectionText;
@property BOOL requiresSelection;
- (instancetype)initForServicePresentationMode:(NSString *)mode withRequestorChain:(NSArray *)chain;
- (instancetype)initForCarbonServicesMenuWithCopyUTIs:(NSArray *)copyUTIs pasteUTIs:(NSArray *)pasteUTIs;
- (BOOL)qualifyEntries:(NSArray *)entries withCompletionHandler:(void (^)(BOOL))handler;
@end
