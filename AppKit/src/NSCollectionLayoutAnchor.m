// SPDX-License-Identifier: MIT
#import <AppKit/NSCollectionLayoutAnchor.h>
@implementation _NSCollectionLayoutAnchor
+ (instancetype)layoutAnchorWithEdges:(unsigned long long)e{return [self layoutAnchorWithEdges:e offset:NSZeroPoint];}
+ (instancetype)layoutAnchorWithEdges:(unsigned long long)e offset:(NSPoint)o{return [[self alloc]initWithEdges:e offset:o anchorPoint:NSZeroPoint offsetIsUnitOffset:0];}
+ (instancetype)layoutAnchorWithEdges:(unsigned long long)e unitOffset:(NSPoint)o{return [[self alloc]initWithEdges:e offset:o anchorPoint:NSZeroPoint offsetIsUnitOffset:1];}
+ (instancetype)layoutAnchorWithAnchorPoint:(NSPoint)p{return [self layoutAnchorWithAnchorPoint:p offset:NSZeroPoint];}
+ (instancetype)layoutAnchorWithAnchorPoint:(NSPoint)p offset:(NSPoint)o{return [[self alloc]initWithEdges:0 offset:o anchorPoint:p offsetIsUnitOffset:0];}
+ (instancetype)layoutAnchorWithAnchorPoint:(NSPoint)p unitOffset:(NSPoint)o{return [[self alloc]initWithEdges:0 offset:o anchorPoint:p offsetIsUnitOffset:1];}
- (instancetype)initWithEdges:(unsigned long long)e offset:(NSPoint)o anchorPoint:(NSPoint)p offsetIsUnitOffset:(signed char)u{self=[super init];if(self){_edges=e;_offset=o;_anchorPoint=p;_offsetIsUnitOffset=u;}return self;}
- (unsigned long long)edges{return _edges;} - (NSPoint)offset{return _offset;} - (NSPoint)anchorPoint{return _anchorPoint;}
- (id)copyWithZone:(NSZone *)zone{(void)zone;return self;} - (id)_apiRepresentation{return self;}
@end
