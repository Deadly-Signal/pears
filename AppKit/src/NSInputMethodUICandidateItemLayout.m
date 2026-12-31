// SPDX-License-Identifier: MIT
#import <AppKit/NSInputMethodUICandidateItemLayout.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSValue.h>

@implementation NSInputMethodUICandidateItemLayout
- (id)identifier { return _identifier; }
- (void)setIdentifier:(id)value { _identifier = [value copy]; }
- (id)annotationAttributes { return _annotationAttributes; }
- (void)setAnnotationAttributes:(id)value { _annotationAttributes = [value copy]; }
- (id)titleAttributes { return _titleAttributes; }
- (void)setTitleAttributes:(id)value { _titleAttributes = [value copy]; }
- (NSMutableDictionary *)cellDictionary
{
    if (!_cellDictionary) _cellDictionary = [[NSMutableDictionary alloc] init];
    return _cellDictionary;
}
- (void)setCellDictionary:(NSMutableDictionary *)value { _cellDictionary = [value mutableCopy]; }
- (void)clearCache { [_cellDictionary removeAllObjects]; }
- (void)setSizeValue:(id)value key:(id)key
{
    if (key) {
        if (value) self.cellDictionary[key] = value;
        else [self.cellDictionary removeObjectForKey:key];
    }
}
- (void)setSizeValue:(id)value candidateItem:(id)item
{
    if (item) [self setSizeValue:value key:[NSValue valueWithNonretainedObject:item]];
}
- (id)sizeValueForCandidateItem:(id)item
{
    return item ? self.cellDictionary[[NSValue valueWithNonretainedObject:item]] : nil;
}
- (id)copyWithZone:(NSZone *)zone
{
    NSInputMethodUICandidateItemLayout *copy = [[[self class] allocWithZone:zone] init];
    copy.identifier = _identifier;
    copy.annotationAttributes = _annotationAttributes;
    copy.titleAttributes = _titleAttributes;
    copy.cellDictionary = _cellDictionary;
    return copy;
}
@end
