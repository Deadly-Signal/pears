// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutSize.h>
@implementation _NSCollectionLayoutSize
+ (instancetype)sizeWithWidth:(_NSCollectionLayoutDimension *)width height:(_NSCollectionLayoutDimension *)height { return [[self alloc] initWithWidth:width height:height]; }
- (instancetype)initWithWidth:(_NSCollectionLayoutDimension *)width height:(_NSCollectionLayoutDimension *)height
{
    self = [super init];
    if (self != nil) { _width = width; _height = height; }
    return self;
}
- (_NSCollectionLayoutDimension *)width { return _width; }
- (_NSCollectionLayoutDimension *)height { return _height; }
- (id)copyWithZone:(NSZone *)zone { (void)zone; return self; }
- (id)_apiRepresentation { return self; }
- (BOOL)isEqual:(id)object { return object == self || ([object isKindOfClass:[_NSCollectionLayoutSize class]] && [_width isEqual:[object width]] && [_height isEqual:[object height]]); }
- (NSUInteger)hash { return [_width hash] ^ ([_height hash] << 1); }
@end
