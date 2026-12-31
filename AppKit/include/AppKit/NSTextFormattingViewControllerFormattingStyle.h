// SPDX-License-Identifier: MIT
#import <Foundation/Foundation.h>
@interface _NSTextFormattingViewControllerFormattingStyle : NSObject <NSCopying, NSSecureCoding, NSCoding> {
    NSString *styleKey;
    uintptr_t _styleKeyLayoutPadding;
    NSString *title;
    uintptr_t _titleLayoutPadding;
    NSDictionary *attributes;
}
@property (nonatomic, readonly) NSString *styleKey;
@property (nonatomic, readonly) NSString *title;
@property (nonatomic, readonly) NSDictionary *attributes;
- (instancetype)initWithStyleKey:(NSString *)key title:(NSString *)title attributes:(NSDictionary *)attributes;
@end
