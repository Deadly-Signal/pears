// SPDX-License-Identifier: MIT
#pragma once

#import <AppKit/NSSavePanel.h>

@interface NSOpenPanel : NSSavePanel
@property (nonatomic) BOOL resolvesAliases;
@property (nonatomic) BOOL canChooseDirectories;
@property (nonatomic) BOOL allowsMultipleSelection;
@property (nonatomic) BOOL canChooseFiles;
@property (nonatomic) BOOL canResolveUbiquitousConflicts;
@property (nonatomic) BOOL canDownloadUbiquitousContents;
@property (nonatomic, getter=isAccessoryViewDisclosed) BOOL accessoryViewDisclosed;
@property (nonatomic, readonly, copy) NSArray *URLs;
@property (nonatomic, readonly) id popUpButton;

+ (instancetype)openPanel;
- (NSArray *)filenames;
- (void)beginForDirectory:(NSString *)directory
                     file:(NSString *)file
                    types:(NSArray *)types
         modelessDelegate:(id)delegate
          didEndSelector:(SEL)selector
              contextInfo:(void *)contextInfo;
@end
