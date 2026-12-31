// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSColor.h>
#import <AppKit/NSEdgeInsets.h>
#import <CoreGraphics/CGImage.h>
#import <AppKit/NSGraphics.h>
#import <Foundation/NSGeometry.h>
#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>

@class NSURL;
@class NSDictionary;
@class NSArray;
@class NSData;
@class NSCoder;
@class NSBundle;
@class NSGraphicsContext;
@class NSPasteboard;
@class NSImageSymbolConfiguration;
@protocol NSImageDelegate;
@protocol NSImageRepProvider;

// Tahoe-compatible image state subset. Keep the private storage order and
// bitfield width in sync with the 25G229 x86-64 class metadata.
@interface NSImage : NSObject {
@private
    NSString *_name;
    NSSize _size;
    id<NSImageRepProvider> _reps;
    NSColor *_backgroundColor;
    __weak id<NSImageDelegate> _imageDelegate;
    NSRect _alignmentRectInNormalizedCoordinates;
    NSString *_accessibilityDescriptionBacking;
    NSEdgeInsets _capInsets;
    long long _resizingMode;
    NSDictionary *_configuration;
    NSColor *_tintColor;
    struct {
        unsigned int scalable : 1;
        unsigned int dataRetained : 1;
        unsigned int uniqueWindow : 1;
        unsigned int sizeWasExplicitlySet : 1;
        unsigned int builtIn : 1;
        unsigned int needsToExpand : 1;
        unsigned int useEPSOnResolutionMismatch : 1;
        unsigned int matchesOnlyOnBestFittingAxis : 1;
        unsigned int colorMatchPreferred : 1;
        unsigned int multipleResolutionMatching : 1;
        unsigned int focusedWhilePrinting : 1;
        unsigned int archiveByName : 1;
        unsigned int unboundedCacheDepth : 1;
        unsigned int flipped : 1;
        unsigned int aliased : 1;
        unsigned int dirtied : 1;
        unsigned int cacheMode : 2;
        unsigned int sampleMode : 3;
        unsigned int resMatchPreferred : 1;
        unsigned int isTemplate : 1;
        unsigned int hasTrivialEdges : 1;
        unsigned int : 8;
    } _flags;
}

+ (instancetype)imageWithSystemSymbolName:(NSString *)name;
+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle;
+ (instancetype)imageWithSymbolName:(NSString *)name;
+ (instancetype)imageWithSymbolName:(NSString *)name accessibilityDescription:(NSString *)description;
+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle accessibilityDescription:(NSString *)description;
+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle variableValue:(double)value;
+ (instancetype)imageWithSymbolName:(NSString *)name bundle:(NSBundle *)bundle variableValue:(double)value accessibilityDescription:(NSString *)description;
+ (instancetype)imageWithSymbolName:(NSString *)name variableValue:(double)value;
+ (instancetype)imageWithSymbolName:(NSString *)name variableValue:(double)value accessibilityDescription:(NSString *)description;
+ (instancetype)imageWithSystemSymbolName:(NSString *)name accessibilityDescription:(NSString *)description;
+ (instancetype)imageWithSystemSymbolName:(NSString *)name variableValue:(double)value;
+ (instancetype)imageWithSystemSymbolName:(NSString *)name variableValue:(double)value accessibilityDescription:(NSString *)description;
- (instancetype)imageWithSymbolConfiguration:(NSImageSymbolConfiguration *)configuration;
- (NSImageSymbolConfiguration *)symbolConfiguration;
- (NSString *)_symbolName;
- (BOOL)_isSymbolImage;
- (id)_symbolFont;
- (long long)_symbolScale;
- (NSImageSymbolConfiguration *)_symbolConfiguration;
- (NSString *)_symbolDescription;
- (NSColor *)templateTintColor;
- (void)setTemplateTintColor:(NSColor *)color;
- (void)lockFocusFlipped:(BOOL)flipped;
- (void)lockFocusOnRepresentation:(id)representation;
- (void)lockFocusWithRect:(NSRect)rect context:(NSGraphicsContext *)context hints:(NSDictionary *)hints flipped:(BOOL)flipped;
- (void)recache;
- (instancetype)initWithSize:(NSSize)size;
- (instancetype)initWithData:(NSData *)data;
- (instancetype)initWithPasteboard:(NSPasteboard *)pasteboard;
- (instancetype)initWithContentsOfFile:(NSString *)path;
- (instancetype)initWithContentsOfURL:(NSURL *)url;
- (instancetype)initWithCGImage:(CGImageRef)image size:(NSSize)size;
- (instancetype)initWithCoder:(NSCoder *)coder;
+ (instancetype)imageNamed:(NSString *)name;
+ (void)registerImage:(NSImage *)image forName:(NSString *)name;
+ (void)unregisterImageForName:(NSString *)name;
+ (instancetype)_accessibilityImageName:(NSString *)name;
@property (nonatomic, readonly, copy) NSString *name;
@property (nonatomic, readonly, copy) NSString *_symbolName;
@property (nonatomic) NSSize size;
@property (nonatomic, copy) NSColor *backgroundColor;
@property (nonatomic, copy) NSColor *tintColor;
@property (nonatomic, copy) NSString *accessibilityDescription;
@property (nonatomic, readonly, getter=isValid) BOOL valid;
@property (nonatomic, readonly, copy) NSArray *representations;
@property (nonatomic) unsigned long long cacheMode;
@property (nonatomic, getter=isTemplate) BOOL template;
@property (nonatomic) long long resizingMode;
@property (nonatomic) signed char matchesOnMultipleResolution;
@property (nonatomic) signed char usesEPSOnResolutionMismatch;
- (BOOL)setName:(NSString *)name;
- (void)addRepresentation:(id)representation;
- (void)removeRepresentation:(id)representation;
- (void)lockFocus;
- (void)unlockFocus;
- (void)encodeWithCoder:(NSCoder *)coder;
- (id)bestRepresentationForRect:(NSRect)rect
                        context:(NSGraphicsContext *)context
                          hints:(NSDictionary *)hints;
- (void)drawInRect:(NSRect)rect
          fromRect:(NSRect)fromRect
         operation:(NSCompositingOperation)operation
          fraction:(double)fraction;
@end
