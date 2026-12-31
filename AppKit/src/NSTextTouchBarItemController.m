// SPDX-License-Identifier: MIT
#import <AppKit/NSTextTouchBarItemController.h>
#import <Foundation/NSDictionary.h>
#import <Foundation/NSString.h>
#import <objc/message.h>
#import <objc/runtime.h>

@implementation NSTextTouchBarItemController
+ (id)nibForItems
{
    // TODO: Load the packaged native nib once bundle resource loading exists.
    return nil;
}
- (id)client { return _client; }
- (void)setClient:(id)client { _client = client; }
- (id)colorPicker { return _colorPicker; }
- (void)setColorPicker:(id)value { _colorPicker = value; }
- (id)textStyle { return _textStyle; }
- (void)setTextStyle:(id)value { _textStyle = value; }
- (id)textAlignment { return _textAlignment; }
- (void)setTextAlignment:(id)value { _textAlignment = value; }
- (id)textAlignments { return _textAlignments; }
- (void)setTextAlignments:(id)value { _textAlignments = value; }
- (id)textList { return _textList; }
- (void)setTextList:(id)value { _textList = value; }
- (id)textListViewController { return _textListViewController; }
- (void)setTextListViewController:(id)value { _textListViewController = value; }
- (id)effectiveTextListViewController { return _textListViewController; }
- (BOOL)usesNarrowTextStyleItem { return _tcFlags.narrowTextStyle != 0; }
- (void)setUsesNarrowTextStyleItem:(BOOL)value { _tcFlags.narrowTextStyle = value != NO; }
- (id)colorPickerItem { return _colorPickerItem; }
- (id)textStyleItem { return _textStyleItem; }
- (id)textAlignmentItem { return _textAlignmentItem; }
- (id)textListItem { return _textListItem; }
- (id)textFormatItem { return _textFormatItem; }
- (void)loadNib { _tcFlags.loaded = 1; }
- (id)itemForIdentifier:(id)identifier
{
    if (!identifier) return nil;
    NSString *name = [identifier respondsToSelector:@selector(UTF8String)] ? identifier : nil;
    if (!name) return nil;
    if ([name isEqualToString:@"NSTouchBarItemIdentifierTextColor"]) return self.colorPickerItem;
    if ([name isEqualToString:@"NSTouchBarItemIdentifierTextStyle"]) return self.textStyleItem;
    if ([name isEqualToString:@"NSTouchBarItemIdentifierTextAlignment"]) return self.textAlignmentItem;
    if ([name isEqualToString:@"NSTouchBarItemIdentifierTextList"]) return self.textListItem;
    return nil;
}
- (void)setSelectedAttributes:(NSDictionary *)attributes isMultiple:(BOOL)multiple
{
    SEL selector = sel_registerName("setSelectedAttributes:isMultiple:");
    id client = (id)_client;
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id, BOOL))objc_msgSend)(client, selector, attributes, multiple);
}
- (void)setSelectedAttributesWithEnumrator:(id)enumerator
{
    if (!enumerator) return;
    void (^visit)(void (^)(NSDictionary *, NSRange, BOOL *)) = enumerator;
    if (visit) {
        __block BOOL first = YES;
        __block BOOL multiple = NO;
        __block NSDictionary *commonAttributes = nil;
        visit(^(NSDictionary *attributes, NSRange range, BOOL *stop) {
            (void)range;
            if (first) {
                commonAttributes = attributes;
                first = NO;
            } else if (![commonAttributes isEqual:attributes]) {
                multiple = YES;
                if (stop) *stop = YES;
            }
        });
        if (!first) [self setSelectedAttributes:commonAttributes isMultiple:multiple];
    }
}
- (void)_changeTextAlignment:(id)value
{
    SEL selector = _cmd;
    id client = (id)_client;
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(client, selector, value);
}
- (void)_changeTextColor:(id)value
{
    SEL selector = _cmd;
    id client = (id)_client;
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(client, selector, value);
}
- (void)_changeTextList:(id)value
{
    SEL selector = _cmd;
    id client = (id)_client;
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(client, selector, value);
}
- (void)_changeTextStyle:(id)value
{
    SEL selector = _cmd;
    id client = (id)_client;
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(client, selector, value);
}
- (void)_reconfigureTextStyle { _textStyleState = _tcFlags.narrowTextStyle; }
- (void)_showTextListPanel:(id)value
{
    SEL selector = _cmd;
    id client = (id)_client;
    if ([client respondsToSelector:selector])
        ((void (*)(id, SEL, id))objc_msgSend)(client, selector, value);
}
@end
