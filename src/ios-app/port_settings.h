// Settings shared by the launcher and the in-game panel. Every option listed here reaches the
// direct Metal renderer or the runtime's input system.
#pragma once

#import <UIKit/UIKit.h>

#include <string>
#include <vector>

namespace port_settings {

// Touch controls: 0.3 to 1.0 and 0.8 to 1.15. The notification is posted when either changes.
extern NSString* const kTouchOpacity;
extern NSString* const kTouchSize;
extern NSString* const kTouchControlsChanged;
extern NSString* const kFillDisplay;
extern NSString* const kHidePerformanceHUD;
extern NSString* const kTouchLayout;

double TouchOpacity();
double TouchSize();

// Hands the saved renderer options to the Metal driver. Call before the app object exists.
void ApplyRendererOptions();
// The saved runtime options, as command line settings.
void AppendArguments(std::vector<std::string>& arguments);

// Rows for a vertical stack. In a running game, options that need a new start say so.
NSArray<UIView*>* GraphicsRows(BOOL inGame);
NSArray<UIView*>* ControllerRows(BOOL inGame);

// Building blocks, for the panels' own rows.
UIView* Row(NSString* title, NSString* detail, UIView* control);
UIView* SwitchRow(NSString* title, NSString* detail, BOOL on, void (^changed)(BOOL));
UIView* Note(NSString* text);

}  // namespace port_settings
