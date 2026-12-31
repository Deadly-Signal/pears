// SPDX-License-Identifier: MIT
#ifndef PEARS_APPKIT_NSNIB_H
#define PEARS_APPKIT_NSNIB_H

#import <Foundation/NSObject.h>

@class NSData, NSArray, NSBundle, NSURL, NSString, NSDictionary;

@interface NSNib : NSObject <NSCoding> {
@private
    NSData *_data;
    NSArray *_images;
    NSArray *_sounds;
    NSBundle *_bundle;
    struct { unsigned int _isKeyed:1; unsigned int _inheritsDecodeTimeBundle:1;
             unsigned int _inheritsDecodeTimePath:1; unsigned int _reserved:29; } _flags;
    NSString *_path;
    id _reusableDecoder;
}
+ (id)_NSNibBindingDeprecationStringForUIItem:(id)item;
+ (id)_NSNibBindingHelpStringForUIItem:(id)item binding:(id)binding;
+ (id)_NSNibObjectIDForUIItemIdentifier:(id)identifier;
+ (id)_NSNibPathForNibID:(id)nibID;
+ (id)_NSNibPathForUIItemIdentifier:(id)identifier;
+ (id)_NSNibRegisterNIBPath:(id)path;
+ (id)_NSNibShortcutNameForUIItemIdentifier:(id)identifier;
+ (signed char)getNibName:(id *)name objectID:(id *)objectID forUserInterfaceItem:(id)item;
- (instancetype)_initWithNibNamed:(NSString *)name bundle:(NSBundle *)bundle options:(unsigned long long)options;
- (instancetype)_initWithPath:(NSString *)path bundle:(NSBundle *)bundle;
- (instancetype)initWithKeyedObjectsDataSettingBundleAtDecodeTime:(NSData *)data;
- (id)_decoderWithZone:(void *)zone;
- (id)_makeDecoderWithZone:(void *)zone;
- (id)_reusableDecoder;
- (void)_setReusableDecoder:(id)decoder;
- (void)_loadNibData;
- (BOOL)_instantiateNibWithExternalNameTable:(NSDictionary *)table options:(NSDictionary *)options;
- (BOOL)_instantiateWithOwner:(id)owner options:(NSDictionary *)options topLevelObjects:(NSArray **)objects;
- (instancetype)initWithContentsOfURL:(NSURL *)url;
- (instancetype)initWithNibData:(NSData *)data bundle:(NSBundle *)bundle;
- (instancetype)initWithNibNamed:(NSString *)name bundle:(NSBundle *)bundle;
- (BOOL)instantiateWithOwner:(id)owner topLevelObjects:(NSArray **)objects;
- (BOOL)instantiateNibWithOwner:(id)owner topLevelObjects:(NSArray **)objects;
- (BOOL)instantiateNibWithExternalNameTable:(NSDictionary *)table;
- (void)setInheritsDecodeTimeBundlePath:(BOOL)value;
- (BOOL)inheritsDecodeTimeBundlePath;
@end

@interface NSNibConnector : NSObject <NSCoding> {
@private
    __weak id _source;
    __weak id _destination;
    NSString *_label;
}
@property (weak) id source;
@property (weak) id destination;
@property (copy) NSString *label;
- (void)establishConnection;
- (void)teardownConnection;
- (void)instantiateWithObjectInstantiator:(id)instantiator;
- (void)replaceObject:(id)object withObject:(id)replacement;
@end

@interface NSNibOutletConnector : NSNibConnector {
@private NSString *_childControllerCreationSelectorName;
}
@property (copy) NSString *childControllerCreationSelectorName;
@end

@interface NSNibControlConnector : NSNibConnector @end

@interface NSNibBindingConnector : NSNibConnector {
@private
    NSString *_binding;
    NSString *_keyPath;
    NSDictionary *_options;
    struct { unsigned int _hasEstablishedConnection:1; unsigned int _reservedNibBindingConnector:31; } _nibBindingConnectorFlags;
    NSNibBindingConnector *_previousConnector;
}
@property (copy) NSString *binding;
@property (copy) NSString *keyPath;
@property (copy) NSDictionary *options;
- (void)establishConnection;
- (void)teardownConnection;
@end

@interface NSNibAXAttributeConnector : NSObject <NSCoding> {
@private id _destination; NSString *_attributeType; NSString *_attributeValue;
}
@property (copy) NSString *attributeType;
@property (copy) NSString *attributeValue;
- (id)source;
- (void)setSource:(id)source;
- (id)destination;
- (void)setDestination:(id)destination;
- (NSString *)label;
- (void)setLabel:(NSString *)label;
- (void)establishConnection;
@end

@interface NSNibAXRelationshipConnector : NSNibConnector
- (void)establishConnection;
@end

@interface NSNibAuxiliaryActionConnector : NSNibConnector {
@private NSString *_trigger;
}
@property (copy) NSString *trigger;
- (void)establishConnection;
@end

@interface NSNibOutletCollectionConnector : NSNibConnector {
@private
    NSString *_runtimeCollectionClassName;
    signed char _addsContentToExistingCollection;
}
@property (copy) NSString *runtimeCollectionClassName;
@property signed char addsContentToExistingCollection;
- (void)establishConnection;
@end

@interface NSNibExternalObjectEntry : NSObject {
@private
    NSString *_key;
    NSString *_objectDescription;
    __weak id _object;
}
@property (readonly, copy) NSString *key;
@property (readonly, copy) NSString *objectDescription;
@property (readonly, weak) id object;
+ (id)entryWithKey:(id)key forObject:(id)object;
- (id)initWithKey:(id)key object:(id)object;
@end

@interface NSNibExternalObjectPlaceholder : NSObject <NSCoding> {
@private NSString *_externalObjectPlaceholderIdentifier;
}
@property (copy) NSString *externalObjectPlaceholderIdentifier;
+ (void)addMappingFromIdentifier:(id)identifier toEntry:(id)entry forCoder:(id)coder;
+ (void)addMappings:(id)mappings forCoder:(id)coder;
+ (id)mappedEntryForCoder:(id)coder withIdentifier:(id)identifier;
+ (void)removeMappingForCoder:(id)coder withIdentifier:(id)identifier;
+ (void)removeMappingsForCoder:(id)coder;
@end

@interface NSIBHelpConnector : NSObject <NSCoding> {
@private
    id _destination;
    NSString *_file;
    NSString *_marker;
}
@property (copy) NSString *label;
@property (copy) NSString *file;
@property (retain) id marker;
- (id)source;
- (void)setSource:(id)source;
- (id)destination;
- (void)setDestination:(id)destination;
- (void)establishConnection;
- (void)instantiateWithObjectInstantiator:(id)instantiator;
- (void)replaceObject:(id)object withObject:(id)replacement;
@end

@interface NSIBObjectData : NSObject <NSCoding> {
@private
    id rootObject;
    id objectTable;
    id nameTable;
    id visibleWindows;
    id connections;
    id firstResponder;
    id fontManager;
    id oidTable;
    unsigned long long nextOid;
    id classTable;
    id instantiatedObjectTable;
    NSString *targetFramework;
    id _document;
    id _objectDataAuxilary;
}
- (id)rootObject;
- (void)setRootObject:(id)object;
- (id)connections;
- (void)setConnections:(id)connections;
- (id)firstResponder;
- (void)setFirstResponder:(id)responder;
- (id)targetFramework;
- (void)setTargetFramework:(id)framework;
- (id)visibleWindows;
- (void)setVisibleWindows:(id)windows;
- (unsigned long long)nextObjectID;
- (void)setNextObjectID:(unsigned long long)objectID;
- (void)nibInstantiateWithOwner:(id)owner topLevelObjects:(id)objects;
@end

@interface NSIBUserDefinedRuntimeAttributesConnector : NSObject <NSCoding> {
@private
    NSArray *keyPaths;
    NSArray *values;
    id _object;
}
@property (copy) NSArray *keyPaths;
@property (copy) NSArray *values;
@property (retain) id object;
- (void)establishConnection;
- (void)instantiateWithObjectInstantiator:(id)instantiator;
- (void)replaceObject:(id)object withObject:(id)replacement;
@end

#endif
