// The screen before the game: PortLibrary intro, Play, Load ISO and Settings.
#pragma once

#import <Foundation/Foundation.h>

// Shows the launcher and runs the main run loop until the player starts the game. Returns the
// disc image to play. Call on the main thread before the runtime starts.
NSURL* RunLauncher(NSURL* documents);
