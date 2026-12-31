// SPDX-License-Identifier: MIT
#pragma once

#import <Foundation/NSObject.h>
@class NSSet;
@class TIInputContextHistory;

@interface NSInputContextHistory : NSObject {
@private
    TIInputContextHistory *_tiInputContextHistory;
}
+ (id)inputContextHistoryWithTIInputContextHistory:(id)history;
- (instancetype)initWithInputContextHistory:(id)history;
- (instancetype)initWithRecipientIdentifiers:(id)identifiers;
- (instancetype)initWithRecipientIdentifiers:(id)recipients senderIdentifiers:(id)senders;
- (instancetype)initWithThreadIdentifier:(id)identifier participantsIDtoNamesMap:(id)map firstPersonIDs:(id)ids primaryRecipients:(id)primary secondaryRecipients:(id)secondary infoDict:(id)info;
@property (readonly, nonatomic) TIInputContextHistory *tiInputContextHistory;
@property (readonly, nonatomic) NSSet *senderIdentifiers;
@property (readonly, nonatomic) NSSet *recipientIdentifiers;
@property (readonly, nonatomic) NSSet *recipientNames;
- (void)addEntry:(id)entry;
- (void)addNewParticipantWithIdentifier:(id)identifier name:(id)name;
- (void)addTextEntry:(id)entry timestamp:(id)timestamp senderIdentifier:(id)sender;
- (void)addTextEntry:(id)entry timestamp:(id)timestamp senderIdentifier:(id)sender entryIdentifier:(id)identifier;
- (void)didFinishAddingEntriesToInputContextHistory;
- (void)updateRecipientNames:(id)names;
@end
