// Finds and checks the player's FIFA 17 disc image.
#pragma once

#import <Foundation/Foundation.h>

enum class DiscState { kMissing, kReady, kUnreadable, kWrongGame, kWrongVersion };

struct DiscCheck {
  DiscState state = DiscState::kMissing;
  NSURL* url = nil;
  // One sentence for the player.
  NSString* message = nil;
};

// Reads the image's directory and hashes default.xex (24 MB). Call off the main thread.
DiscCheck CheckDisc(NSURL* url);

// The image in Documents to play, whatever its file name: the last one that passed, or any other
// ISO that passes. Remembers the answer by size and date, so later launches skip the hash.
DiscCheck FindDisc(NSURL* documents);
