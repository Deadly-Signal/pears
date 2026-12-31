// SPDX-License-Identifier: MIT
#import <AppKit/NSBorderlessLayerTreeProjectionWindow.h>
#import <AppKit/NSGlassEffectViewMaterialContext.h>
#import <AppKit/NSIntelligenceUIPlatterView.h>
#import <AppKit/NSWTUIDirectionalLightEffectView.h>
#import <AppKit/NSWTUILightEffectPalette.h>
#import <AppKit/NSWTUIPonderingTextEffect.h>
#import <AppKit/NSWTUITextChunk.h>
#import <AppKit/NSWTUITextEffectID.h>
#import <AppKit/NSWTUITextEffectView.h>
#import <AppKit/NSWTUITextPreview.h>
#import <AppKit/NSWTUIView.h>
#import <Foundation/NSMutableDictionary.h>
#import <Foundation/NSString.h>
#import <Foundation/NSString.h>
#import <assert.h>

int main(void)
{
    _NSGlassEffectViewMaterialContext *context =
        [[_NSGlassEffectViewMaterialContext alloc] initWithMaterial:@"m" style:@"s"];
    _NSGlassEffectViewMaterialContext *copy = [context copy];
    assert([copy.material isEqual:@"m"] && [copy.style isEqual:@"s"]);
    _NSIntelligenceUIPlatterView *platter =
        [[_NSIntelligenceUIPlatterView alloc] initWithFrame:NSMakeRect(0, 0, 40, 20)];
    platter.audioLevel = 2.0;
    assert(platter.audioLevel == 1.0);
    _NSWTUITextChunk *chunk = [[_NSWTUITextChunk alloc] initChunkWithIdentifier:@"chunk"];
    assert([chunk.identifier isEqual:@"chunk"]);
    _NSWTUITextEffectView *effects = [[_NSWTUITextEffectView alloc] initWithSource:nil];
    _NSWTUIPonderingTextEffect *effect =
        [[_NSWTUIPonderingTextEffect alloc] initWithRange:NSMakeRange(2, 3) effectView:effects];
    id key = [effects addEffect:effect];
    assert(key != nil && effects.textEffects.count == 1);
    [effects removeEffect:effect];
    assert(effects.textEffects.count == 0);
    assert([_NSWTUILightEffectPalette ponderingPurple] != nil);
    _NSWTUIDirectionalLightEffectView *lighting =
        [[_NSWTUIDirectionalLightEffectView alloc] initWithPalette:nil];
    assert(lighting.gradientLayer != nil);
    assert([[_NSWTUITextEffectID alloc] init] != nil);
    assert([[_NSWTUIView alloc] initWithFrame:NSZeroRect] != nil);
    return 0;
}
