// SPDX-License-Identifier: MIT
// Focused NSImageSymbolConfiguration ABI and value-semantics checks.
#import <AppKit/NSImageSymbolConfiguration.h>
#import <Foundation/NSArray.h>
#import <objc/runtime.h>
#import <math.h>

#define CHECK(condition) do { if (!(condition)) return __LINE__; } while (0)

int test_nsimagesymbolconfiguration_compat(void)
{
    NSImageSymbolConfiguration *base = [NSImageSymbolConfiguration configurationWithPointSize:18 weight:0.25 scale:2];
    NSImageSymbolConfiguration *invalid = [NSImageSymbolConfiguration configurationWithPointSize:NAN weight:INFINITY scale:99];
    NSImageSymbolConfiguration *title = [NSImageSymbolConfiguration configurationWithTextStyle:@"largeTitle"];
    NSImageSymbolConfiguration *applied = [base configurationByApplyingConfiguration:
        [NSImageSymbolConfiguration configurationWithScale:3]];
    id copied = [base copy];
    CHECK(base.pointSize == 18 && base.weight == 0.25 && base.scale == 2);
    CHECK(invalid.pointSize == 0 && invalid.weight == 0 && invalid.scale == 0);
    CHECK(title.pointSize == 34 && [title isEqual:[NSImageSymbolConfiguration configurationWithTextStyle:@"largeTitle"]]);
    CHECK(applied.scale == 3 && applied.pointSize == 18 && applied.weight == 0.25);
    CHECK(copied != base && [copied isEqual:base] && [copied hash] == [base hash]);
    CHECK([NSImageSymbolConfiguration configurationWithVariableValue:2 variableValueMode:99].variableValueMode == 0);
    CHECK([NSImageSymbolConfiguration configurationWithHierarchicalColors:@[]].renderingStyle == 1);
    CHECK([NSImageSymbolConfiguration configurationWithPaletteColors:@[]].renderingStyle == 2);
    Ivar ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_pointSize");
    CHECK(ivar && ivar_getOffset(ivar) == 0x8);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_weight"); CHECK(ivar && ivar_getOffset(ivar) == 0x10);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_scale"); CHECK(ivar && ivar_getOffset(ivar) == 0x18);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_renderingStyle"); CHECK(ivar && ivar_getOffset(ivar) == 0x20);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_colors"); CHECK(ivar && ivar_getOffset(ivar) == 0x28);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_prefersMulticolor"); CHECK(ivar && ivar_getOffset(ivar) == 0x30);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_variableValueMode"); CHECK(ivar && ivar_getOffset(ivar) == 0x38);
    ivar = class_getInstanceVariable([NSImageSymbolConfiguration class], "_colorRenderingMode"); CHECK(ivar && ivar_getOffset(ivar) == 0x40);
    return 0;
}

int main(void)
{
    return test_nsimagesymbolconfiguration_compat();
}
