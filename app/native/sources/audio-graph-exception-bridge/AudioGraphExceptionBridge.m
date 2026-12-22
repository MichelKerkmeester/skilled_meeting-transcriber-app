// ───────────────────────────────────────────────────────────────
// MODULE: Audio Graph Exception Bridge
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#import "AudioGraphExceptionBridge.h"

static NSString *const TranscriberAudioGraphErrorDomain = @"TranscriberAudioGraph";

static NSError *TranscriberAudioGraphExceptionError(NSException *exception, NSString *operation) {
    return [NSError errorWithDomain:TranscriberAudioGraphErrorDomain
                               code:1
                           userInfo:@{NSLocalizedDescriptionKey:
                                          [NSString stringWithFormat:@"%@ failed: %@", operation,
                                           exception.reason ?: exception.name]}];
}

@interface TranscriberAudioInputState ()
@property(nonatomic, readwrite, nullable) AVAudioFormat *outputFormat;
@property(nonatomic, readwrite, nullable) NSError *error;
@end

@implementation TranscriberAudioInputState
@end

TranscriberAudioInputState *TranscriberAudioGraphReadInputState(AVAudioEngine *engine) {
    TranscriberAudioInputState *state = [[TranscriberAudioInputState alloc] init];
    @try {
        AVAudioFormat *format = [engine.inputNode outputFormatForBus:0];
        if (format.streamDescription == NULL) {
            state.error = [NSError errorWithDomain:TranscriberAudioGraphErrorDomain
                                              code:3
                                          userInfo:@{NSLocalizedDescriptionKey:
                                                         @"The microphone input format is unavailable"}];
        } else {
            state.outputFormat = format;
        }
    } @catch (NSException *exception) {
        state.error = TranscriberAudioGraphExceptionError(exception, @"Read microphone input state");
    }
    return state;
}

NSError *TranscriberAudioGraphSetInputDevice(AVAudioEngine *engine, AudioObjectID deviceID) {
    @try {
        AudioUnit audioUnit = engine.inputNode.audioUnit;
        if (audioUnit == NULL) {
            return [NSError errorWithDomain:TranscriberAudioGraphErrorDomain
                                       code:4
                                   userInfo:@{NSLocalizedDescriptionKey:
                                                  @"No audio unit is available for preferred input routing"}];
        }
        OSStatus status = AudioUnitSetProperty(
            audioUnit,
            kAudioOutputUnitProperty_CurrentDevice,
            kAudioUnitScope_Global,
            0,
            &deviceID,
            sizeof(deviceID)
        );
        if (status != noErr) {
            return [NSError errorWithDomain:NSOSStatusErrorDomain
                                       code:status
                                   userInfo:@{NSLocalizedDescriptionKey:
                                                  @"Could not select the requested microphone"}];
        }
        return nil;
    } @catch (NSException *exception) {
        return TranscriberAudioGraphExceptionError(exception, @"Select microphone input device");
    }
}

NSError *TranscriberAudioGraphInstallInputTap(
    AVAudioEngine *engine,
    AVAudioNodeBus bus,
    AVAudioFrameCount bufferSize,
    AVAudioFormat *format,
    AVAudioNodeTapBlock block
) {
    @try {
        [engine.inputNode installTapOnBus:bus bufferSize:bufferSize format:format block:block];
        return nil;
    } @catch (NSException *exception) {
        return TranscriberAudioGraphExceptionError(exception, @"Install microphone tap");
    }
}

NSError *TranscriberAudioGraphPrepareEngine(AVAudioEngine *engine) {
    @try {
        [engine prepare];
        return nil;
    } @catch (NSException *exception) {
        return TranscriberAudioGraphExceptionError(exception, @"Prepare audio engine");
    }
}

NSError *TranscriberAudioGraphStartEngine(AVAudioEngine *engine) {
    @try {
        NSError *error = nil;
        if (![engine startAndReturnError:&error]) {
            return error ?: [NSError errorWithDomain:TranscriberAudioGraphErrorDomain
                                                 code:2
                                             userInfo:@{NSLocalizedDescriptionKey: @"Start audio engine failed"}];
        }
        return nil;
    } @catch (NSException *exception) {
        return TranscriberAudioGraphExceptionError(exception, @"Start audio engine");
    }
}

NSError *TranscriberAudioGraphRemoveInputTap(AVAudioEngine *engine, AVAudioNodeBus bus) {
    @try {
        [engine.inputNode removeTapOnBus:bus];
        return nil;
    } @catch (NSException *exception) {
        return TranscriberAudioGraphExceptionError(exception, @"Remove microphone tap");
    }
}

NSError *TranscriberAudioGraphStopEngine(AVAudioEngine *engine) {
    @try {
        [engine stop];
        return nil;
    } @catch (NSException *exception) {
        return TranscriberAudioGraphExceptionError(exception, @"Stop audio engine");
    }
}
