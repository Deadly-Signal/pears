// SPDX-License-Identifier: MIT
#import <AppKit/NSPressureConfiguration.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSString.h>
@implementation NSPressureConfiguration
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init { return [self initWithPressureBehavior:NSPressureBehaviorPrimary]; }
- (instancetype)initWithPressureBehavior:(NSPressureBehavior)behavior {
    if ((self=[super init])) _pressureBehavior=(NSInteger)behavior; return self;
}
- (NSPressureBehavior)pressureBehavior { return (NSPressureBehavior)_pressureBehavior; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (void)encodeWithCoder:(NSCoder *)coder { [coder encodeInteger:_pressureBehavior forKey:@"pressureBehavior"]; }
- (instancetype)initWithCoder:(NSCoder *)coder { return [self initWithPressureBehavior:(NSPressureBehavior)[coder decodeIntegerForKey:@"pressureBehavior"]]; }
- (NSString *)description { return [NSString stringWithFormat:@"<%@: %p; pressureBehavior=%ld>",NSStringFromClass(self.class),self,(long)_pressureBehavior]; }
@end
