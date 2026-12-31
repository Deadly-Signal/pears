// SPDX-License-Identifier: MIT
#import <Foundation/Foundation.h>

@interface _NSTextFormattingViewControllerComponent : NSObject <NSCopying, NSSecureCoding, NSCoding> {
    NSString *componentKey;
    long long preferredSize;
}
@property (nonatomic, readonly) NSString *componentKey;
@property (nonatomic, readonly) long long preferredSize;
- (instancetype)initWithComponentKey:(NSString *)key;
- (instancetype)initWithComponentKey:(NSString *)key preferredSize:(long long)size;
@end
