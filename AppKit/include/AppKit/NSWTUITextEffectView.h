// SPDX-License-Identifier: MIT
#pragma once
#import <AppKit/NSWTUIView.h>
@class NSMutableDictionary;
@protocol _NSWTUITextPreviewSource;
@interface _NSWTUITextEffectView : _NSWTUIView {
@private signed char _sourceIsAsync; __weak id<_NSWTUITextPreviewSource> _source; NSMutableDictionary *_textEffects;
}
@property (retain, nonatomic) NSMutableDictionary *textEffects;
@property signed char sourceIsAsync;
@property (weak) id<_NSWTUITextPreviewSource> source;
- (instancetype)initWithSource:(id<_NSWTUITextPreviewSource>)source;
- (id)addEffect:(id)effect;
- (void)removeEffect:(id)effect;
- (void)updateSnapshotForEffectID:(id)effectID;
@end
