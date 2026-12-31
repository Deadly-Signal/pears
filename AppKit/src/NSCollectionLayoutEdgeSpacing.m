// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutEdgeSpacing.h>
@implementation _NSCollectionLayoutEdgeSpacing
+ (instancetype)defaultSpacing { return [self spacingForLeading:nil top:nil trailing:nil bottom:nil]; }
+ (instancetype)fixedSpacing:(double)value { id s=[_NSCollectionLayoutSpacing fixedSpacing:value]; return [self spacingForLeading:s top:s trailing:s bottom:s]; }
+ (instancetype)flexibleSpacing:(double)value { id s=[_NSCollectionLayoutSpacing flexibleSpacing:value]; return [self spacingForLeading:s top:s trailing:s bottom:s]; }
+ (instancetype)spacingForLeading:(id)leading top:(id)top trailing:(id)trailing bottom:(id)bottom { return [[self alloc] initWithLeading:leading top:top trailing:trailing bottom:bottom]; }
- (instancetype)initWithLeading:(id)leading top:(id)top trailing:(id)trailing bottom:(id)bottom { self=[super init]; if(self){_leading=leading;_top=top;_trailing=trailing;_bottom=bottom;} return self; }
- (id)leading{return _leading;} - (id)top{return _top;} - (id)trailing{return _trailing;} - (id)bottom{return _bottom;}
- (id)copyWithZone:(NSZone *)zone{(void)zone;return self;} - (id)_apiRepresentation{return self;}
@end
