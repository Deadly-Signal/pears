// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSAttributedString.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>

@class NSImage;

@interface NSSuggestionItem : NSObject <NSCopying> {
@private
    id _representedObject;
    NSAttributedString *_attributedTitle;
    NSAttributedString *_attributedSecondaryTitle;
    NSString *_toolTip;
    NSImage *_image;
}
- (instancetype)initWithRepresentedValue:(id)value title:(NSString *)title;
- (instancetype)initWithRepresentedValue:(id)value attributedTitle:(NSAttributedString *)title;
- (instancetype)initWithRepresentedObject:(id)object title:(NSString *)title;
- (instancetype)initWithRepresentedObject:(id)object attributedTitle:(NSAttributedString *)title;
@property (copy) id representedObject;
@property (copy) NSString *title;
@property (copy) NSAttributedString *attributedTitle;
@property (copy) NSString *secondaryTitle;
@property (copy) NSAttributedString *attributedSecondaryTitle;
@property (copy) NSString *toolTip;
@property (copy) NSImage *image;
@end

@interface NSSuggestionItemSection : NSObject <NSCopying> {
@private
    NSString *_title;
    NSArray *_items;
}
- (instancetype)initWithItems:(NSArray *)items;
- (instancetype)initWithTitle:(NSString *)title items:(NSArray *)items;
@property (copy) NSString *title;
@property (copy) NSArray *items;
@end

@interface NSSuggestionItemResponse : NSObject <NSCopying> {
@private
    NSArray *_itemSections;
    long long _phase;
    long long _preferredHighlight;
}
- (instancetype)initWithItemSections:(NSArray *)sections;
- (instancetype)initWithItems:(NSArray *)items;
@property (copy) NSArray *itemSections;
@property long long phase;
@property long long preferredHighlight;
@end
