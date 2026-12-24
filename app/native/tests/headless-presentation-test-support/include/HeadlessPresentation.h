// ───────────────────────────────────────────────────────────────
// MODULE: Headless Presentation Test Support
// ───────────────────────────────────────────────────────────────
// SPDX-License-Identifier: Apache-2.0
#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@class NSWindow;

/// True once the load-time guard has taken over NSWindow ordering in this test process.
FOUNDATION_EXPORT BOOL TranscriberHeadlessPresentationIsActive(void);

/// How many requests to bring a window on screen the guard has absorbed since load.
FOUNDATION_EXPORT NSInteger TranscriberHeadlessPresentationAbsorbedOrderCount(void);

/// Orders a window in for real, fully transparent and passing pointer events through,
/// for the rare test whose view only updates in a window the WindowServer holds.
/// The window also counts as visible.
FOUNDATION_EXPORT void TranscriberHeadlessPresentationOrderInTransparent(NSWindow *window);

/// The folders and files no test process may open. The last one is a decoy in the temporary folder,
/// so a test can prove the seal without going near the real ones.
FOUNDATION_EXPORT NSArray<NSString *> *TranscriberTestHostSealedPaths(void);

/// A sealed preference domain nobody uses, so a test can prove that seal as well.
FOUNDATION_EXPORT NSString *const TranscriberTestHostDecoyDomain;

/// Why a hand-run check finds no downloaded model in a test host, and where the way out is described.
/// A check that needs one stops with it, through requireLastingModelHome() of the test target or at the
/// end of its own message.
FOUNDATION_EXPORT NSString *const TranscriberTestHostModelsHint;

/// Removes the folders in the given one that belong to a test host or command line tool that no longer
/// runs. Every host does this for the temporary folder of the account when it starts and ends.
FOUNDATION_EXPORT void TranscriberTestHostRemoveDeadFolders(NSString *folder);

/// The one place for a file a person looks at after the run, such as the picture of a failed render.
/// It stays, so a file in it has a fixed name and the next run writes over it.
FOUNDATION_EXPORT NSURL *TranscriberTestHostKeptFolder(void);

/// Runs the block and returns how many sounds it tried to play past the app's own silent output.
/// Outside such a block one try ends the test host with a message.
FOUNDATION_EXPORT NSInteger TranscriberTestHostSoundsPlayed(NS_NOESCAPE void (^block)(void));

NS_ASSUME_NONNULL_END
