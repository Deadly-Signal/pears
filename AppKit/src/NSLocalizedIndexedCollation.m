// SPDX-License-Identifier: MIT
#import <AppKit/NSLocalizedIndexedCollation.h>
#import <Foundation/NSArray.h>
#import <Foundation/NSString.h>
#import <Foundation/NSLocale.h>
#import <Foundation/NSMutableArray.h>
#import <Foundation/NSDictionary.h>
#import <objc/message.h>

static NSArray *NLICollationTitles(NSString *language)
{
    NSString *letters = @"A B C D E F G H I J K L M N O P Q R S T U V W X Y Z";
    // Keep locale tailoring explicit and bounded; other locales use the common
    // Latin index. TODO: match full ICU/CLDR locale-specific tailoring.
    if ([language isEqualToString:@"sv"]) letters = @"A B C D E F G H I J K L M N O P Q R S T U V W X Y Z Å Ä Ö";
    else if ([language isEqualToString:@"da"] || [language isEqualToString:@"no"])
        letters = @"A B C D E F G H I J K L M N O P Q R S T U V W X Y Z Æ Ø Å";
    else if ([language isEqualToString:@"de"]) letters = @"A B C D E F G H I J K L M N O P Q R S T U V W X Y Z Ä Ö Ü";
    else if ([language isEqualToString:@"es"]) letters = @"A B C D E F G H I J K L M N Ñ O P Q R S T U V W X Y Z";
    else if ([language isEqualToString:@"pt"]) letters = @"A Á Â Ã B C Ç D E É Ê F G H I Í J K L M N O Ó Ô Õ P Q R S T U Ú V W X Y Z";
    else if ([language isEqualToString:@"pl"]) letters = @"A Ą B C Ć D E Ę F G H I J K L Ł M N Ń O Ó P R S Ś T U W Y Z Ź Ż";
    else if ([language isEqualToString:@"cs"]) letters = @"A B C Č D E F G H I J K L M N O P Q R Ř S Š T U V W X Y Z Ž";
    else if ([language isEqualToString:@"sk"]) letters = @"A Á Ä B C Č D Ď E É F G H I Í J K L Ĺ Ľ M N Ň O Ó Ô P Q R Ŕ S Š T Ť U Ú V W X Y Z Ž";
    else if ([language isEqualToString:@"hu"]) letters = @"A Á B C Cs D Dz Dzs E É F G H I Í J K L Ly M N Ny O Ó Ö Ő P Q R S Sz T Ty U Ú Ü Ű V W X Y Z Zs";
    else if ([language isEqualToString:@"ro"]) letters = @"A Ă Â B C D E F G H I Î J K L M N O P Q R S Ș T Ț U V W X Y Z";
    else if ([language isEqualToString:@"tr"]) letters = @"A B C Ç D E F G Ğ H I İ J K L M N O Ö P R S Ş T U Ü V Y Z";
    else if ([language isEqualToString:@"ru"]) letters = @"А Б В Г Д Е Ё Ж З И Й К Л М Н О П Р С Т У Ф Х Ц Ч Ш Щ Ъ Ы Ь Э Ю Я";
    else if ([language isEqualToString:@"uk"]) letters = @"А Б В Г Ґ Д Е Є Ж З И І Ї Й К Л М Н О П Р С Т У Ф Х Ц Ч Ш Щ Ю Я";
    else if ([language isEqualToString:@"bg"]) letters = @"А Б В Г Д Е Ж З И Й К Л М Н О П Р С Т У Ф Х Ц Ч Ш Щ Ъ Ь Ю Я";
    else if ([language isEqualToString:@"el"]) letters = @"Α Β Γ Δ Ε Ζ Η Θ Ι Κ Λ Μ Ν Ξ Ο Π Ρ Σ Τ Υ Φ Χ Ψ Ω";
    else if ([language isEqualToString:@"ja"]) letters = @"あ い う え お か き く け こ さ し す せ そ た ち つ て と な に ぬ ね の は ひ ふ へ ほ ま み む め も や ゆ よ ら り る れ ろ わ";
    else if ([language isEqualToString:@"ko"]) letters = @"ㄱ ㄲ ㄴ ㄷ ㄸ ㄹ ㅁ ㅂ ㅃ ㅅ ㅆ ㅇ ㅈ ㅉ ㅊ ㅋ ㅌ ㅍ ㅎ";
    else if ([language isEqualToString:@"vi"]) letters = @"A Ă Â B C D Đ E Ê G H I K L M N O Ô Ơ P Q R S T U Ư V X Y";
    else if ([language isEqualToString:@"th"]) letters = @"ก ข ฃ ค ฅ ฆ ง จ ฉ ช ซ ญ ฎ ฏ ฐ ฑ ฒ ณ ด ต ถ ท ธ น บ ป ผ ฝ พ ฟ ภ ม ย ร ล ว ศ ษ ส ห ฬ อ ฮ";
    else if ([language isEqualToString:@"hi"]) letters = @"अ आ इ ई उ ऊ ऋ ए ऐ ओ औ क ख ग घ ङ च छ ज झ ञ ट ठ ड ढ ण त थ द ध न प फ ब भ म य र ल व श ष स ह";
    else if ([language isEqualToString:@"ar"]) letters = @"ا ب ت ث ج ح خ د ذ ر ز س ش ص ض ط ظ ع غ ف ق ك ل م ن ه و ي";
    else if ([language isEqualToString:@"he"]) letters = @"א ב ג ד ה ו ז ח ט י כ ל מ נ ס ע פ צ ק ר ש ת";
    else if ([language isEqualToString:@"zh"]) letters = @"A B C D E F G H J K L M N O P Q R S T W X Y Z";

    NSMutableArray *result = [NSMutableArray arrayWithObject:@"#"];
    [result addObjectsFromArray:[letters componentsSeparatedByString:@" "]];
    return [result copy];
}

@implementation _NSLocalizedIndexedCollation
+ (instancetype)currentCollation
{
    static NSMutableDictionary *cache;
    @synchronized (self) {
        NSLocale *locale = [NSLocale currentLocale];
        NSString *identifier = [locale localeIdentifier] ?: @"";
        if (cache == nil) cache = [NSMutableDictionary new];
        _NSLocalizedIndexedCollation *value = cache[identifier];
        if (value == nil) {
            value = [[self alloc] init];
            value->_localeIdentifier = [identifier copy];
            value->_sectionTitles = NLICollationTitles([locale languageCode] ?: @"");
            cache[identifier] = value;
        }
        return value;
    }
}
- (NSArray *)sectionTitles { return _sectionTitles ?: NLICollationTitles(@""); }
- (long long)sectionTitleIndexForTitle:(id)title
{
    if (![title isKindOfClass:[NSString class]] || [title length] == 0)
        return (long long)[[self sectionTitles] count] - 1;
    NSString *candidate = [[title substringToIndex:1] uppercaseString];
    NSArray *titles = [self sectionTitles];
    NSUInteger exact = [titles indexOfObject:candidate];
    if (exact != NSNotFound) return (long long)exact;
    // For decomposable Latin accents, map the base character to its section.
    NSString *decomposed = [candidate decomposedStringWithCanonicalMapping];
    if ([decomposed length] > 0) {
        NSString *base = [decomposed substringToIndex:1];
        NSUInteger baseIndex = [titles indexOfObject:base];
        if (baseIndex != NSNotFound) return (long long)baseIndex;
    }
    return (long long)[titles count] - 1;
}
- (long long)sectionForObject:(id)object collationStringSelector:(SEL)selector
{
    if (object == nil || selector == NULL || ![object respondsToSelector:selector])
        return (long long)[[self sectionTitles] count] - 1;
    id value = ((id (*)(id, SEL))objc_msgSend)(object, selector);
    return [self sectionTitleIndexForTitle:value];
}
- (NSArray *)sortedArrayFromArray:(NSArray *)array collationStringSelector:(SEL)selector
{
    if (![array isKindOfClass:[NSArray class]]) return [NSArray array];
    NSComparisonResult (^compareObjects)(id, id) = ^NSComparisonResult(id left, id right) {
        id av = (selector != NULL && [left respondsToSelector:selector]) ? ((id (*)(id, SEL))objc_msgSend)(left, selector) : nil;
        id bv = (selector != NULL && [right respondsToSelector:selector]) ? ((id (*)(id, SEL))objc_msgSend)(right, selector) : nil;
        NSString *a = [av isKindOfClass:[NSString class]] ? av : @"";
        NSString *b = [bv isKindOfClass:[NSString class]] ? bv : @"";
        NSComparisonResult order = [a localizedCompare:b];
        if (order != NSOrderedSame) return order;
        long long sectionA = [self sectionTitleIndexForTitle:a];
        long long sectionB = [self sectionTitleIndexForTitle:b];
        return sectionA < sectionB ? NSOrderedAscending : (sectionA > sectionB ? NSOrderedDescending : NSOrderedSame);
    };
    // Insertion sort preserves source order whenever locale comparison ties.
    NSMutableArray *sorted = [NSMutableArray arrayWithCapacity:[array count]];
    for (id object in array) {
        NSUInteger position = [sorted count];
        while (position > 0 && compareObjects(object, sorted[position - 1]) == NSOrderedAscending)
            position--;
        [sorted insertObject:object atIndex:position];
    }
    return [sorted copy];
}
@end
