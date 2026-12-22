// ───────────────────────────────────────────────────────────────
// MODULE: Audio Graph Exception Bridge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#import <Foundation/Foundation.h>
#import <AVFAudio/AVFAudio.h>
#import <CoreAudio/CoreAudio.h>

NS_ASSUME_NONNULL_BEGIN

/// Result of reading AVAudioEngine's input node while inside the Objective-C
/// exception boundary. Swift cannot catch the NSExceptions AVFAudio may raise
/// while a hardware route is settling.
@interface TranscriberAudioInputState : NSObject
@property(nonatomic, readonly, nullable) AVAudioFormat *outputFormat;
@property(nonatomic, readonly, nullable) NSError *error;
@end

FOUNDATION_EXPORT TranscriberAudioInputState *TranscriberAudioGraphReadInputState(
    AVAudioEngine *engine
);

FOUNDATION_EXPORT NSError * _Nullable TranscriberAudioGraphSetInputDevice(
    AVAudioEngine *engine,
    AudioObjectID deviceID
);

FOUNDATION_EXPORT NSError * _Nullable TranscriberAudioGraphInstallInputTap(
    AVAudioEngine *engine,
    AVAudioNodeBus bus,
    AVAudioFrameCount bufferSize,
    AVAudioFormat * _Nullable format,
    AVAudioNodeTapBlock block
);
FOUNDATION_EXPORT NSError * _Nullable TranscriberAudioGraphPrepareEngine(AVAudioEngine *engine);
FOUNDATION_EXPORT NSError * _Nullable TranscriberAudioGraphStartEngine(AVAudioEngine *engine);
FOUNDATION_EXPORT NSError * _Nullable TranscriberAudioGraphRemoveInputTap(AVAudioEngine *engine, AVAudioNodeBus bus);
FOUNDATION_EXPORT NSError * _Nullable TranscriberAudioGraphStopEngine(AVAudioEngine *engine);

NS_ASSUME_NONNULL_END
