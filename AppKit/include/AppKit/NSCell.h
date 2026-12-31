// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
#import <Foundation/NSString.h>
#import <Foundation/NSCoder.h>
#import <Foundation/NSGeometry.h>

@class NSControl, NSImage, NSFont, NSMutableDictionary, NSFormatter;
@class NSMenu, NSAttributedString, NSTouch, NSTimer;
@class NSEvent;

@interface NSCell : NSObject <NSCoding> {
@protected
    id _contents;
    struct {
        unsigned int state : 1;
        unsigned int highlighted : 1;
        unsigned int disabled : 1;
        unsigned int editable : 1;
        unsigned int type : 2;
        unsigned int vCentered : 1;
        unsigned int hCentered : 1;
        unsigned int bordered : 1;
        unsigned int bezeled : 1;
        unsigned int selectable : 1;
        unsigned int scrollable : 1;
        unsigned int continuous : 1;
        unsigned int actOnMouseDown : 1;
        unsigned int isLeaf : 1;
        unsigned int invalidObjectValue : 1;
        unsigned int invalidFont : 1;
        unsigned int lineBreakMode : 3;
        unsigned int inTableView : 1;
        unsigned int allowsAppearanceEffects : 1;
        unsigned int singleLineMode : 1;
        unsigned int actOnMouseDragged : 1;
        unsigned int isLoaded : 1;
        unsigned int truncateLastLine : 1;
        unsigned int dontActOnMouseUp : 1;
        unsigned int isWhite : 1;
        unsigned int useUserKeyEquivalent : 1;
        unsigned int showsFirstResponder : 1;
        unsigned int focusRingType : 2;
        unsigned int wasSelectable : 1;
        unsigned int hasInvalidObject : 1;
        unsigned int allowsEditingTextAttributes : 1;
        unsigned int importsGraphics : 1;
        unsigned int alignment : 3;
        unsigned int layoutDirectionRTL : 1;
        unsigned int backgroundStyle : 3;
        unsigned int cellReserved2 : 4;
        unsigned int refusesFirstResponder : 1;
        unsigned int needsHighlightedText : 1;
        unsigned int dontAllowsUndo : 1;
        unsigned int currentlyEditing : 1;
        unsigned int allowsMixedState : 1;
        unsigned int inMixedState : 1;
        unsigned int sendsActionOnEndEditing : 1;
        unsigned int inSendAction : 1;
        unsigned int menuWasSet : 1;
        unsigned int controlTint : 3;
        unsigned int controlSize : 3;
        unsigned int drawingInRevealover : 1;
        unsigned int needsHighlightedTextHint : 1;
    } _cFlags;
    NSControl *_controlView;
    NSImage *_image;
    NSFont *_font;
    NSMutableDictionary *_textAttributes;
    NSFormatter *_formatter;
    id _representedObject;
    NSString *_userInterfaceItemIdentifier;
    NSMenu *_menu;
    long long _cachedAttributedStringGeneration;
    NSAttributedString *_cachedAttributedStringValue;
    NSTouch *_trackingTouch;
    NSTimer *_touchContinuousTimer;
    void *_overrideTextBoundingRect;
    double _fallbackBackingScaleFactor;
    long long _fallbackBezelPresentationState;
    long long _fallbackSemanticContext;
    unsigned int _forceGladeMetrics : 1;
    unsigned int _writingDirection : 2;
    unsigned int _backgroundStyleIsSet : 1;
    unsigned int _imageInterpolation : 3;
    unsigned int _hasMouseTrackingInfo : 1;
    unsigned int _okToTrack : 1;
    unsigned int _fontWasExplicitlySet : 1;
}

- (instancetype)initTextCell:(NSString *)string;
- (id)objectValue;
- (void)setObjectValue:(id)value;
- (NSString *)stringValue;
- (void)setStringValue:(NSString *)value;
- (NSAttributedString *)attributedStringValue;
- (void)setAttributedStringValue:(NSAttributedString *)value;
- (NSFormatter *)formatter;
- (void)setFormatter:(NSFormatter *)formatter;
- (int)intValue;
- (void)setIntValue:(int)value;
- (NSInteger)integerValue;
- (void)setIntegerValue:(NSInteger)value;
- (float)floatValue;
- (void)setFloatValue:(float)value;
- (double)doubleValue;
- (void)setDoubleValue:(double)value;
- (BOOL)hasValidObjectValue;
- (NSString *)title;
- (void)setTitle:(NSString *)value;
- (BOOL)isEnabled;
- (void)setEnabled:(BOOL)enabled;
- (BOOL)isEditable;
- (void)setEditable:(BOOL)editable;
- (BOOL)isSelectable;
- (void)setSelectable:(BOOL)selectable;
- (BOOL)isContinuous;
- (void)setContinuous:(BOOL)continuous;
- (long long)state;
- (void)setState:(long long)state;
- (BOOL)allowsMixedState;
- (void)setAllowsMixedState:(BOOL)allowsMixedState;
- (BOOL)isHighlighted;
- (void)setHighlighted:(BOOL)highlighted;
- (NSControl *)controlView;
- (void)setControlView:(NSControl *)controlView;
@property (nonatomic, retain) NSFont *font;
- (long long)alignment;
- (void)setAlignment:(long long)alignment;
- (long long)userInterfaceLayoutDirection;
- (void)setUserInterfaceLayoutDirection:(long long)direction;
- (BOOL)isBezeled;
- (void)setBezeled:(BOOL)bezeled;
- (BOOL)isBordered;
- (void)setBordered:(BOOL)bordered;
- (void)setCellType:(long long)type;
- (long long)type;
- (long long)cellType;
- (void)setImagePosition:(long long)position;
- (NSUInteger)hitTestForEvent:(NSEvent *)event
                        inRect:(NSRect)rect
                        ofView:(id)view;
- (NSRect)drawingRectForBounds:(NSRect)bounds;
- (NSRect)imageRectForBounds:(NSRect)bounds;
- (NSRect)titleRectForBounds:(NSRect)bounds;
- (void)drawWithFrame:(NSRect)frame inView:(id)view;
- (void)drawInteriorWithFrame:(NSRect)frame inView:(id)view;
- (NSSize)cellSize;
- (NSSize)cellSizeForBounds:(NSRect)bounds;
- (BOOL)startTrackingAt:(NSPoint)point inView:(id)view;
- (BOOL)continueTracking:(NSPoint)lastPoint at:(NSPoint)point inView:(id)view;
- (void)stopTracking:(NSPoint)lastPoint at:(NSPoint)point
              inView:(id)view mouseIsUp:(BOOL)mouseIsUp;
- (BOOL)trackMouse:(NSEvent *)event inRect:(NSRect)rect
            ofView:(id)view untilMouseUp:(BOOL)untilMouseUp;
- (BOOL)keyDown:(NSEvent *)event inRect:(NSRect)rect ofView:(id)view;
- (BOOL)keyUp:(NSEvent *)event inRect:(NSRect)rect ofView:(id)view;
- (NSUInteger)focusRingType;
- (void)setFocusRingType:(NSUInteger)type;
- (BOOL)showsFirstResponder;
- (void)setShowsFirstResponder:(BOOL)shows;
- (BOOL)refusesFirstResponder;
- (void)setRefusesFirstResponder:(BOOL)refuses;
- (NSString *)accessibilityTitle;
- (id)accessibilityValue;
- (id)accessibilityRole;
- (BOOL)isAccessibilityElement;
@property (nonatomic, retain) NSImage *image;
@property (nonatomic, retain) id representedObject;
- (instancetype)initWithCoder:(NSCoder *)coder;
- (void)encodeWithCoder:(NSCoder *)coder;
@end
