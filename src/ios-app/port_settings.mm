#import "port_settings.h"

#import <GameController/GameController.h>

#import "background_shaders.h"
#include "../renderer_options.h"

#include <algorithm>
#include <cstdlib>
#include <span>

#ifndef PORT_LAUNCHER_PREVIEW
#include <rex/settings_registry.h>
#endif

namespace port_settings {

NSString* const kTouchOpacity = @"TouchOpacity";
NSString* const kTouchSize = @"TouchSize";
NSString* const kTouchControlsChanged = @"TouchControlsChanged";
NSString* const kFillDisplay = @"FillDisplay";
NSString* const kHidePerformanceHUD = @"HidePerformanceHUD";
NSString* const kTouchLayout = @"TouchLayout";

namespace {

struct Choice {
  const char* title;
  const char* value;
};

struct Option {
  const char* title;
  const char* detail;
  // Option names, separated by spaces when one choice sets several.
  const char* names;
  std::span<const Choice> choices;
  int initial;
};

constexpr Choice kResolution[] = {{"720p", "1"}, {"1440p", "2"}};
constexpr Choice kOutput[] = {{"720p", "720"}, {"1080p", "1080"}, {"1440p", "1440"}};
constexpr Choice kUpscaling[] = {{"Bilinear", "false"}, {"MetalFX", "true"}};
constexpr Choice kFiltering[] = {{"Game", "-1"}, {"4×", "3"}, {"8×", "4"}, {"16×", "5"}};
constexpr Choice kDeadzone[] = {{"Off", "0.0"}, {"8%", "0.08"}, {"15%", "0.15"}, {"25%", "0.25"}};

// Renderer options, read by the Metal driver when it starts.
constexpr Option kRenderer[] = {
    {"Render resolution", "1440p is much heavier on the GPU.",
     "draw_resolution_scale_x draw_resolution_scale_y", kResolution, 0},
    {"Screen output", "Size of the final picture before it fills the display.",
     "metal_output_height", kOutput, 1},
    {"Upscaling", "MetalFX is sharper. It works when the output is larger than the render.",
     "metal_presenter_use_metalfx", kUpscaling, 1},
    {"Texture filtering", "Keeps the pitch sharp at an angle.", "anisotropic_override",
     kFiltering, 0},
};

// Runtime options, which also change while the game runs.
constexpr Option kInput[] = {
    {"Left stick deadzone", "Raise it if your superstar walks on their own.",
     "hid.left_stick_deadzone", kDeadzone, 1},
    {"Right stick deadzone", "", "hid.right_stick_deadzone", kDeadzone, 1},
};
constexpr auto kVibration = "hid.vibration";

NSUserDefaults* Defaults() { return NSUserDefaults.standardUserDefaults; }

NSString* Key(const char* names) {
  return [@"Port." stringByAppendingString:[NSString stringWithUTF8String:names]];
}

int Selected(const Option& option) {
  if (NSString* stored = [Defaults() stringForKey:Key(option.names)]) {
    const std::string value(stored.UTF8String);
    for (size_t i = 0; i < option.choices.size(); ++i) {
      if (value == option.choices[i].value) {
        return int(i);
      }
    }
  }
  return option.initial;
}

template <typename Function>
void EachName(const char* names, Function&& function) {
  std::string rest(names);
  while (!rest.empty()) {
    const size_t space = rest.find(' ');
    function(rest.substr(0, space));
    rest = space == std::string::npos ? "" : rest.substr(space + 1);
  }
}

void SetLive(const std::string& name, const std::string& value) {
#ifndef PORT_LAUNCHER_PREVIEW
  auto& registry = rex::GetSettingsRegistry();
  if (registry.Find(name)) {
    (void)registry.SetText(name, value);
  }
#endif
}

bool Vibration() {
  return [Defaults() objectForKey:Key(kVibration)] ? [Defaults() boolForKey:Key(kVibration)] : true;
}

UIView* OptionRow(const Option& option, BOOL live) {
  NSMutableArray<NSString*>* titles = [NSMutableArray array];
  for (const Choice& choice : option.choices) {
    [titles addObject:[NSString stringWithUTF8String:choice.title]];
  }
  UISegmentedControl* control = [[UISegmentedControl alloc] initWithItems:titles];
  control.selectedSegmentIndex = Selected(option);
  const Option* saved = &option;
  [control addAction:[UIAction actionWithHandler:^(UIAction* action) {
    const NSInteger index = ((UISegmentedControl*)action.sender).selectedSegmentIndex;
    if (index < 0 || size_t(index) >= saved->choices.size()) {
      return;
    }
    const char* value = saved->choices[size_t(index)].value;
    [Defaults() setObject:[NSString stringWithUTF8String:value] forKey:Key(saved->names)];
    if (live) {
      EachName(saved->names, [value](const std::string& name) { SetLive(name, value); });
    }
  }] forControlEvents:UIControlEventValueChanged];
  return Row([NSString stringWithUTF8String:option.title],
             [NSString stringWithUTF8String:option.detail], control);
}

UIView* SliderRow(NSString* title, NSString* key, double value, float low, float high) {
  UISlider* slider = [UISlider new];
  slider.minimumValue = low;
  slider.maximumValue = high;
  slider.value = float(value);
  slider.accessibilityLabel = title;
  [slider.widthAnchor constraintEqualToConstant:190].active = YES;
  [slider addAction:[UIAction actionWithHandler:^(UIAction* action) {
    [Defaults() setFloat:((UISlider*)action.sender).value forKey:key];
    [NSNotificationCenter.defaultCenter postNotificationName:kTouchControlsChanged object:nil];
  }] forControlEvents:UIControlEventValueChanged];
  return Row(title, nil, slider);
}

double Saved(NSString* key, double initial, double low, double high) {
  return [Defaults() objectForKey:key] ? std::clamp([Defaults() doubleForKey:key], low, high)
                                       : initial;
}

}  // namespace

double TouchOpacity() { return Saved(kTouchOpacity, 1.0, 0.3, 1.0); }
double TouchSize() { return Saved(kTouchSize, 1.0, 0.8, 1.15); }

void ApplyRendererOptions() {
  std::string options;
  for (const Option& option : kRenderer) {
    const char* value = option.choices[size_t(Selected(option))].value;
    EachName(option.names, [&](const std::string& name) {
      options += "--" + name + "=" + value + " ";
    });
  }
  // Options already in the environment come last, so they win.
  if (const char* given = std::getenv("REX_METAL_OPTIONS")) {
    options += given;
  }
  setenv("REX_METAL_OPTIONS", options.c_str(), 1);
}

void AppendArguments(std::vector<std::string>& arguments) {
  for (const Option& option : kInput) {
    arguments.push_back(std::string("--") + option.names + "=" +
                        option.choices[size_t(Selected(option))].value);
  }
  arguments.push_back(std::string("--") + kVibration + "=" + (Vibration() ? "true" : "false"));
}

UIView* Row(NSString* title, NSString* detail, UIView* control) {
  UILabel* name = [UILabel new];
  name.text = title;
  name.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
  name.textColor = UIColor.labelColor;
  name.numberOfLines = 0;
  UIStackView* words = [[UIStackView alloc] initWithArrangedSubviews:@[ name ]];
  words.axis = UILayoutConstraintAxisVertical;
  words.spacing = 2;
  if (detail.length) {
    UILabel* more = [UILabel new];
    more.text = detail;
    more.font = [UIFont preferredFontForTextStyle:UIFontTextStyleCaption1];
    more.textColor = UIColor.secondaryLabelColor;
    more.numberOfLines = 0;
    [words addArrangedSubview:more];
  }
  UIStackView* row = [[UIStackView alloc] initWithArrangedSubviews:control ? @[ words, control ] : @[ words ]];
  row.spacing = 16;
  row.alignment = UIStackViewAlignmentCenter;
  [row.heightAnchor constraintGreaterThanOrEqualToConstant:52].active = YES;
  if (control) {
    [control setContentCompressionResistancePriority:UILayoutPriorityRequired
                                             forAxis:UILayoutConstraintAxisHorizontal];
    [control setContentHuggingPriority:UILayoutPriorityRequired
                               forAxis:UILayoutConstraintAxisHorizontal];
    control.accessibilityLabel = title;
  }
  return row;
}

UIView* SwitchRow(NSString* title, NSString* detail, BOOL on, void (^changed)(BOOL)) {
  UISwitch* toggle = [UISwitch new];
  toggle.on = on;
  [toggle addAction:[UIAction actionWithHandler:^(UIAction* action) {
    changed(((UISwitch*)action.sender).isOn);
  }] forControlEvents:UIControlEventValueChanged];
  return Row(title, detail, toggle);
}

UIView* Note(NSString* text) {
  UILabel* label = [UILabel new];
  label.text = text;
  label.font = [UIFont preferredFontForTextStyle:UIFontTextStyleFootnote];
  label.textColor = UIColor.secondaryLabelColor;
  label.numberOfLines = 0;
  return label;
}

NSArray<UIView*>* GraphicsRows(BOOL inGame) {
  NSMutableArray<UIView*>* rows = [NSMutableArray array];
  if (inGame) {
    [rows addObject:Note(@"Graphics changes apply after you fully close and reopen the game.")];
  }
  for (const Option& option : kRenderer) {
    [rows addObject:OptionRow(option, NO)];
  }
  [rows addObject:SwitchRow(@"Background shader compilation",
                            @"Fewer pauses in new stadiums. Some effects may appear late.",
                            background_shaders::Enabled(fifa17::kBackgroundByDefault), ^(BOOL on) {
                              [Defaults() setBool:on forKey:background_shaders::kKey];
                            })];
  if (!inGame) {
    [rows addObject:SwitchRow(@"Fill the screen", @"Stretches the 16:9 picture. Off keeps its shape.",
                              [Defaults() boolForKey:kFillDisplay], ^(BOOL on) {
                                [Defaults() setBool:on forKey:kFillDisplay];
                              })];
    [rows addObject:SwitchRow(@"Performance HUD", @"Frame rate, CPU, GPU, memory and heat.",
                              ![Defaults() boolForKey:kHidePerformanceHUD], ^(BOOL on) {
                                [Defaults() setBool:!on forKey:kHidePerformanceHUD];
                              })];
  }
  return rows;
}

NSArray<UIView*>* ControllerRows(BOOL inGame) {
  NSMutableArray<UIView*>* rows = [NSMutableArray array];
  GCController* pad = GCController.controllers.firstObject;
  UILabel* state = [UILabel new];
  state.text = pad ? @"Connected" : @"Not connected";
  state.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
  state.textColor = UIColor.secondaryLabelColor;
  [rows addObject:Row(pad ? (pad.vendorName ?: @"Controller") : @"Controller",
                      pad ? @"Touch controls hide while it is connected."
                          : @"Pair an Xbox, PlayStation or MFi controller in iPhone Settings, Bluetooth.",
                      state)];
  [rows addObject:SwitchRow(@"Vibration", nil, Vibration(), ^(BOOL on) {
          [Defaults() setBool:on forKey:Key(kVibration)];
          SetLive(kVibration, on ? "true" : "false");
        })];
  for (const Option& option : kInput) {
    [rows addObject:OptionRow(option, YES)];
  }
  [rows addObject:SliderRow(@"Touch button opacity", kTouchOpacity, TouchOpacity(), 0.3f, 1.0f)];
  [rows addObject:SliderRow(@"Touch button size", kTouchSize, TouchSize(), 0.8f, 1.15f)];
  if (!inGame) {
    UIButton* reset = [UIButton buttonWithType:UIButtonTypeSystem];
    [reset setTitle:@"Reset" forState:UIControlStateNormal];
    reset.enabled = [Defaults() objectForKey:kTouchLayout] != nil;
    [reset addAction:[UIAction actionWithHandler:^(UIAction* action) {
      [Defaults() removeObjectForKey:kTouchLayout];
      ((UIButton*)action.sender).enabled = NO;
    }] forControlEvents:UIControlEventTouchUpInside];
    [rows addObject:Row(@"Touch layout", @"Tap Layout during the game to move each button.", reset)];
  }
  return rows;
}

}  // namespace port_settings
