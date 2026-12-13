//
//  HBEscape.h
//  HotBox
//
//  The hotd0g escape, living inside the container process.
//
//  Chain (see README):
//    com.apple.siri.VoiceShortcuts.xpc  ->  resolveBookmarkData with a forged
//    FileProvider id  ->  FPSandboxingURLWrapper.scope  ->
//    sandbox_extension_consume  ->  this process may read/write the target.
//
//  Because a guest app is dlopen()ed into this very process, one grant covers
//  the container UI and every imported app. No helper app, no token paste.
//
//  hotd0g: lostfnm. Probe build for HotBox (AGPL-3.0).
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// /private/var/mobile/Containers/Data/Application — every app's data container.
extern NSString *const HBRootAppContainers;
/// /private/var/mobile/Media — camera roll, shared media.
extern NSString *const HBRootMedia;
/// /private/var/mobile/Library — preferences, wallpaper descriptors, app support.
extern NSString *const HBRootLibrary;

/// Posted on the main thread whenever the escape state or the log changes.
extern NSNotificationName const HBEscapeDidChangeNotification;

@interface HBEscapeRootStatus : NSObject
@property (nonatomic, copy) NSString *path;
@property (nonatomic, assign) BOOL granted;
@property (nonatomic, assign) BOOL readableBefore;
@property (nonatomic, copy, nullable) NSString *message;
@end

@interface HBEscape : NSObject

/// Process-wide instance. Declared as a plain class method so Swift imports it
/// as `HBEscape.shared()` rather than as a class property.
+ (instancetype)shared;

/// YES once the XPC connection to siriactionsd is up.
@property (nonatomic, readonly, getter=isConnected) BOOL connected;
/// YES when a carrier bookmark is loaded and carries a FileProvider id.
@property (nonatomic, readonly) BOOL hasCarrier;
/// Path of the carrier folder, when it can be resolved.
@property (nonatomic, copy, readonly, nullable) NSString *carrierPath;
/// One entry per root, in the order returned by +rootPaths.
@property (nonatomic, copy, readonly) NSArray<HBEscapeRootStatus *> *rootStatuses;
/// Human readable log, oldest first.
@property (nonatomic, copy, readonly) NSArray<NSString *> *logLines;

+ (NSArray<NSString *> *)rootPaths;

/// Persists a bookmark of a folder picked in Files ("On My iPhone").
/// The folder contents are never read; only its FileProvider id is borrowed.
- (BOOL)storeCarrierBookmark:(NSData *)bookmark error:(NSString *_Nullable *_Nullable)error;
- (BOOL)adoptSelfCarrier;

/// Wipes the remembered carrier, the logs and every root status.
- (void)forgetAll;
- (void)clearCarrier;
- (nullable NSData *)storedCarrierBookmark;

/// Connects to VoiceShortcuts if needed. Safe to call repeatedly.
- (BOOL)prepareIfNeeded;

/// Rewrites the carrier bookmark for `path` and consumes the returned scope.
- (BOOL)grantRoot:(NSString *)path;
/// Grants every root; returns how many succeeded.
- (NSInteger)grantAllRoots;

/// Issues a sandbox extension token for a path inside an already granted root.
- (nullable NSString *)issueTokenForPath:(NSString *)path;

/// Loads the carrier (if any) and grants everything. Used by the probe button.
- (void)startAutomatic;

- (void)clearLog;
- (void)appendLog:(NSString *)line;

@end

NS_ASSUME_NONNULL_END
