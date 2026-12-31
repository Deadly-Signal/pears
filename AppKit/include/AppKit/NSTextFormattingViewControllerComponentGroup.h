// SPDX-License-Identifier: MIT
#import <Foundation/Foundation.h>
@class _NSTextFormattingViewControllerComponent;
@interface _NSTextFormattingViewControllerComponentGroup : NSObject <NSCopying, NSSecureCoding, NSCoding> {
    NSArray *components;
}
@property (nonatomic, readonly) NSArray<_NSTextFormattingViewControllerComponent *> *components;
- (instancetype)initWithComponents:(NSArray *)components;
- (instancetype)initWithComponentKeys:(NSArray<NSString *> *)keys;
@end
