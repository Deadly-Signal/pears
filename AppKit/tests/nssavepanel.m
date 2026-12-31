// SPDX-License-Identifier: MIT
// Exercise NSSavePanel content-type and final filename extension policy.
#import <AppKit/NSSavePanel.h>
#import <AppKit/NSView.h>
#import <Foundation/NSURL.h>
#import <Foundation/NSNumber.h>
#import <objc/runtime.h>

@interface TestSaveContentType : NSObject
@property (nonatomic, copy) NSString *preferredFilenameExtension;
@property (nonatomic, copy) NSString *identifier;
@end

@implementation TestSaveContentType
@end

@interface TestSavePanelDelegate : NSObject <NSOpenSavePanelDelegate>
@property BOOL acceptsURL;
@property NSUInteger validationCount;
@property (nonatomic, copy) NSString *replacementName;
@property BOOL returnsInvalidName;
@end

@implementation TestSavePanelDelegate
- (BOOL)panel:(NSSavePanel *)panel validateURL:(NSURL *)url error:(NSError **)error
{
    (void)panel;
    (void)url;
    (void)error;
    self.validationCount++;
    return self.acceptsURL;
}
- (NSString *)panel:(NSSavePanel *)panel
    nameFieldStringValueForEntered:(NSString *)enteredString
{
    (void)panel;
    if (self.returnsInvalidName)
        return (NSString *)(id)@42;
    return self.replacementName ?: enteredString;
}
@end

@interface TestNameField : NSObject
@property BOOL extensionHidden;
@end

@implementation TestNameField
@end

int main(void)
{
    TestSaveContentType *text = [[TestSaveContentType alloc] init];
    text.preferredFilenameExtension = @"txt";
    TestSaveContentType *pdf = [[TestSaveContentType alloc] init];
    pdf.preferredFilenameExtension = @"pdf";
    pdf.identifier = @"public.pdf";
    TestSaveContentType *equivalentPDF = [[TestSaveContentType alloc] init];
    equivalentPDF.preferredFilenameExtension = @"other-pdf-extension";
    equivalentPDF.identifier = @"public.pdf";

    NSSavePanel *panel = [NSSavePanel savePanel];
    panel.directoryURL = [NSURL fileURLWithPath:@"folder/../Documents"
                                    isDirectory:NO];
    if (![panel.directoryURL.path hasSuffix:@"/Documents"] ||
        ![panel.directoryURL.absoluteString hasSuffix:@"/Documents/"])
        return 13;
    panel.directoryURL = [NSURL URLWithString:@"https://example.invalid/files"];
    if (![panel.directoryURL.absoluteString
            isEqualToString:@"https://example.invalid/files"])
        return 14;
    panel.directoryURL = nil;
    if (panel.directoryURL != nil)
        return 15;
    panel.nameFieldStringValue = @"report.pdf";
    panel.directoryURL = [NSURL fileURLWithPath:@"relative/place"
                                    isDirectory:NO];
    if (![panel.directoryURL.path hasSuffix:@"/relative/place"] ||
        ![panel.directoryURL.absoluteString hasSuffix:@"/relative/place/"] ||
        ![panel.nameFieldStringValue isEqualToString:@"report.pdf"])
        return 22;

    NSView *accessory = [[NSView alloc] init];
    panel.accessoryView = accessory;
    if (panel.accessoryView != accessory)
        return 16;
    panel.accessoryView = nil;
    if (panel.accessoryView != nil)
        return 17;

    panel.canCreateDirectories = YES;
    panel.canSelectHiddenExtension = YES;
    if (!panel.canCreateDirectories || !panel.canSelectHiddenExtension)
        return 18;
    panel.canCreateDirectories = NO;
    panel.canSelectHiddenExtension = NO;
    if (panel.canCreateDirectories || panel.canSelectHiddenExtension)
        return 19;

    TestNameField *nameField = [[TestNameField alloc] init];
    panel.extensionHidden = YES;
    Ivar nameFieldIvar = class_getInstanceVariable([NSSavePanel class],
                                                    "_nameField");
    if (nameFieldIvar == NULL)
        return 29;
    object_setIvar(panel, nameFieldIvar, nameField);
    panel.nameFieldStringValue = @"hidden.txt";
    if (!panel.extensionHidden || !nameField.extensionHidden)
        return 30;
    panel.extensionHidden = NO;
    if (nameField.extensionHidden)
        return 31;

    panel.allowedContentTypes = @[text, pdf];
    panel.requiredFileType = @".pdf";
    if (![panel.requiredFileType isEqualToString:@"pdf"] ||
        ![panel.currentExtension isEqualToString:@"pdf"])
        return 34;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/item.txt"];
    if (![panel.finalURL.pathExtension isEqualToString:@"pdf"])
        return 35;
    panel.requiredFileType = nil;
    if (panel.currentContentType != text ||
        ![panel.currentExtension isEqualToString:@"txt"])
        return 1;

    panel.allowedContentTypes = @[text, @"not-a-content-type", pdf, @42];
    if (panel.allowedContentTypes.count != 2 ||
        panel.allowedContentTypes[0] != text ||
        panel.allowedContentTypes[1] != pdf)
        return 23;
    panel.currentContentType = equivalentPDF;
    if (panel.currentContentType != equivalentPDF)
        return 27;
    panel.allowedContentTypes = @[text, pdf];
    if (panel.currentContentType != pdf)
        return 28;
    id priorContentType = panel.currentContentType;
    panel.currentContentType = @"not-a-content-type";
    if (panel.currentContentType != priorContentType)
        return 24;

    panel.allowedFileTypes = @[@"txt", @".pdf", @""];
    if (panel.allowedFileTypes.count != 2 ||
        ![panel.allowedFileTypes[0] isEqualToString:@"txt"] ||
        ![panel.allowedFileTypes[1] isEqualToString:@"pdf"])
        return 20;
    panel.allowedFileTypes = nil;
    if (panel.allowedFileTypes.count != 0)
        return 21;
    panel.allowedContentTypes = @[text, pdf];

    panel.nameFieldStringValue = @"draft.pdf";
    panel.allowedContentTypes = @[text, pdf];
    if (panel.currentContentType != pdf ||
        ![panel.currentExtension isEqualToString:@"pdf"])
        return 9;
    panel.nameFieldStringValue = @"";
    panel.allowedContentTypes = @[text, pdf];
    if (panel.currentContentType != text ||
        ![panel.currentExtension isEqualToString:@"txt"])
        return 10;

    const unichar invalidNameCharacters[] = {
        'b', 'a', 'd', 2, 'f', 'i', 'l', 'e', '\r', 'n', 'a', 'm', 'e', '\n',
        0x85, '.', 'p', 'd', 'f'
    };
    NSString *invalidName = [NSString
        stringWithCharacters:invalidNameCharacters
                      length:sizeof(invalidNameCharacters) /
                            sizeof(invalidNameCharacters[0])];
    panel.nameFieldStringValue = invalidName;
    if (![panel.nameFieldStringValue isEqualToString:@"bad file name  .pdf"] ||
        panel.currentContentType != pdf)
        return 6;

    panel.nameFieldStringValue = @"notes.PDF";
    if (panel.currentContentType != pdf ||
        ![panel.nameFieldStringValue isEqualToString:@"notes.PDF"])
        return 2;

    panel.nameFieldStringValue = @"notes";
    panel.currentContentType = pdf;
    if (![panel.nameFieldStringValue isEqualToString:@"notes.pdf"] ||
        panel.currentContentType != pdf)
        return 11;
    panel.currentContentType = text;
    if (![panel.nameFieldStringValue isEqualToString:@"notes.pdf"])
        return 12;

    TestSavePanelDelegate *delegate = [[TestSavePanelDelegate alloc] init];
    delegate.replacementName = @"renamed.txt";
    panel.openSaveDelegate = delegate;
    panel.nameFieldStringValue = @"entered";
    if (![panel.nameFieldStringValue isEqualToString:@"renamed.txt"] ||
        panel.currentContentType != text)
        return 25;
    delegate.returnsInvalidName = YES;
    panel.nameFieldStringValue = @"fallback.pdf";
    if (![panel.nameFieldStringValue isEqualToString:@"fallback.pdf"] ||
        panel.currentContentType != pdf)
        return 26;
    panel.openSaveDelegate = nil;

    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/report"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"report.pdf"] ||
        ![panel.URL.pathExtension isEqualToString:@"pdf"])
        return 3;

    panel.allowsOtherFileTypes = YES;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/archive.zip"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"archive.zip"])
        return 4;

    panel.allowsOtherFileTypes = NO;
    panel.currentContentType = text;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/report.zip"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"report.txt"])
        return 5;

    delegate = [[TestSavePanelDelegate alloc] init];
    panel.delegate = delegate;
    NSURL *acceptedURL = panel.finalURL;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/rejected.txt"];
    if (panel.finalURL != acceptedURL || delegate.validationCount != 1)
        return 7;
    delegate.acceptsURL = YES;
    panel.finalURL = [NSURL fileURLWithPath:@"/tmp/accepted.txt"];
    if (![panel.finalURL.lastPathComponent isEqualToString:@"accepted.txt"] ||
        delegate.validationCount != 2)
        return 8;
    return 0;
}
