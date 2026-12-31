// SPDX-License-Identifier: MIT
#pragma once
#import <Foundation/NSObject.h>
#import <Foundation/NSGeometry.h>
@interface _NSCollectionLayoutAnchor : NSObject <NSCopying> {
@private unsigned long long _edges; NSPoint _offset; NSPoint _anchorPoint; signed char _offsetIsUnitOffset;
}
@property (readonly, nonatomic) unsigned long long edges;
@property (readonly, nonatomic) NSPoint offset;
@property (readonly, nonatomic) NSPoint anchorPoint;
+ (instancetype)layoutAnchorWithEdges:(unsigned long long)edges;
+ (instancetype)layoutAnchorWithEdges:(unsigned long long)edges offset:(NSPoint)offset;
+ (instancetype)layoutAnchorWithEdges:(unsigned long long)edges unitOffset:(NSPoint)offset;
+ (instancetype)layoutAnchorWithAnchorPoint:(NSPoint)point;
+ (instancetype)layoutAnchorWithAnchorPoint:(NSPoint)point offset:(NSPoint)offset;
+ (instancetype)layoutAnchorWithAnchorPoint:(NSPoint)point unitOffset:(NSPoint)offset;
- (instancetype)initWithEdges:(unsigned long long)edges offset:(NSPoint)offset anchorPoint:(NSPoint)point offsetIsUnitOffset:(signed char)unit;
@end
