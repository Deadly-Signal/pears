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

+ (instancetype)openPanel;
- (NSArray *)filenames;
@end
