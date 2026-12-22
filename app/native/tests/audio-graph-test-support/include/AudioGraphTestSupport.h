// ───────────────────────────────────────────────────────────────
// MODULE: Audio Graph Test Support
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#import <AVFAudio/AVFAudio.h>

NS_ASSUME_NONNULL_BEGIN

/// Hardware-free engine that raises real NSExceptions at selected graph operations.
@interface TranscriberFaultInjectingAudioEngine : AVAudioEngine
@property(nonatomic, copy) NSArray<NSString *> *failingOperations;
@property(nonatomic, readonly, copy) NSArray<NSString *> *operations;
@property(nonatomic, readonly) BOOL hasInstalledTap;
@end

NS_ASSUME_NONNULL_END
