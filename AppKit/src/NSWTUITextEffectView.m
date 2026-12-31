// SPDX-License-Identifier: MIT
#import <AppKit/NSWTUITextEffectView.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSDictionary.h>
@implementation _NSWTUITextEffectView
- (instancetype)initWithSource:(id<_NSWTUITextPreviewSource>)source { self = [super initWithFrame:NSZeroRect]; if (self) { _source = source; _textEffects = [NSMutableDictionary dictionary]; } return self; }
- (BOOL)isFlipped { return YES; }
- (id<_NSWTUITextPreviewSource>)source { return _source; }
- (void)setSource:(id<_NSWTUITextPreviewSource>)source { _source = source; [self setNeedsDisplay:YES]; }
- (NSMutableDictionary *)textEffects { return _textEffects; }
- (void)setTextEffects:(NSMutableDictionary *)effects { _textEffects = [effects mutableCopy] ?: [NSMutableDictionary dictionary]; [self setNeedsDisplay:YES]; }
- (BOOL)sourceIsAsync { return _sourceIsAsync; }
- (void)setSourceIsAsync:(BOOL)value { _sourceIsAsync = value; }
- (id)addEffect:(id)effect { if (!effect) return nil; id key = [effect respondsToSelector:@selector(effectID)] ? [effect valueForKey:@"effectID"] : effect; if (!key) key = effect; _textEffects[key] = effect; [self setNeedsDisplay:YES]; return key; }
- (void)removeEffect:(id)effect { if (!effect) return; id key = [effect respondsToSelector:@selector(effectID)] ? [effect valueForKey:@"effectID"] : effect; [_textEffects removeObjectForKey:key ?: effect]; [self setNeedsDisplay:YES]; }
- (void)updateSnapshotForEffectID:(id)effectID { id effect = _textEffects[effectID]; if ([effect respondsToSelector:@selector(updateSnapshot:)]) [effect performSelector:@selector(updateSnapshot:) withObject:nil]; [self setNeedsDisplay:YES]; }
- (void)drawRect:(NSRect)dirtyRect { (void)dirtyRect; [super drawRect:dirtyRect]; }
@end
