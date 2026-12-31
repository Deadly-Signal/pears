// SPDX-License-Identifier: MIT
#import <AppKit/NSView.h>
#import <AppKit/NSMenuItem.h>
@interface _NSMenuServicesView : NSView {
@private
    NSString *_bundlePath;
    NSString *_categoryName;
    double _minimumWidths[3];
    double _actualWidths[3];
    double _categoryNameWidth;
    NSImage *_image;
    NSMenuItem *_explicitMenuItem;
    struct { unsigned int _shouldDrawCategoryArea:1; unsigned int _shouldDrawCategoryName:1; unsigned int _imageLoadHasBegun:1; unsigned int _imageIsLoaded:1; unsigned int _inDrawRect:1; unsigned int _isSpacer:1; unsigned int _isEditServicesItem:1; unsigned int _isNoServiceApplyItem:1; unsigned int _iconIsDefaultBrowser:1; unsigned int reserved:23; } _flags;
}
@property (copy, nonatomic) NSString *bundlePath;
@property (copy, nonatomic) NSString *categoryName;
@property (retain, nonatomic) NSMenuItem *explicitMenuItem;
@property (nonatomic) BOOL shouldDrawCategoryName;
@property (nonatomic) BOOL shouldDrawCategoryArea;
@property (nonatomic) BOOL isSpacer;
@property (nonatomic) BOOL isEditServicesItem;
@property (nonatomic) BOOL isNoServicesApplyItem;
@property (nonatomic) BOOL iconIsDefaultBrowser;
- (NSMenuItem *)representingMenuItem;
- (void)sizeToFit;
@end
