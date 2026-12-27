#import "launcher.h"

#import <GameController/GameController.h>
#import <UIKit/UIKit.h>
#import <UniformTypeIdentifiers/UniformTypeIdentifiers.h>

#import "disc_image.h"
#import "port_settings.h"

#include <cmath>

namespace {

NSString* const kSite = @"https://portlibrary.com";
NSString* const kDiscName = @"FIFA 17.iso";

UIColor* Hex(uint32_t rgb, CGFloat alpha = 1) {
  return [UIColor colorWithRed:(rgb >> 16 & 255) / 255.0 green:(rgb >> 8 & 255) / 255.0
                          blue:(rgb & 255) / 255.0 alpha:alpha];
}
UIColor* Ink() { return Hex(0x0B0D12); }
UIColor* Text() { return Hex(0xEEF1F7); }
UIColor* Muted() { return Hex(0x98A1B5); }
UIColor* Lime() { return Hex(0xB6F23E); }

UIFont* Wide(CGFloat size, UIFontWeight weight) {
  return [UIFont systemFontOfSize:size weight:weight width:UIFontWidthExpanded];
}

void OpenSite() {
  [UIApplication.sharedApplication openURL:[NSURL URLWithString:kSite] options:@{}
                         completionHandler:nil];
}

}  // namespace

// MARK: - PortLibrary mark

// The site's logo, a console on a shelf, as layers so that the intro can draw it.
@interface PortMarkView : UIView
- (void)animateIn;
@end

@implementation PortMarkView {
  CALayer* _art;
  CAShapeLayer* _screen;
  CAShapeLayer* _pad;
}

- (instancetype)initWithFrame:(CGRect)frame {
  if ((self = [super initWithFrame:frame])) {
    self.isAccessibilityElement = NO;
    _art = [CALayer layer];
    _art.bounds = CGRectMake(0, 0, 256, 256);
    [self.layer addSublayer:_art];
    [self add:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(0, 0, 256, 256) cornerRadius:58]
         fill:Lime()];
    [self add:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(97, 34, 62, 16) cornerRadius:4]
         fill:Hex(0x0B0D12, 0.5)];
    [self add:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(76, 58, 104, 30) cornerRadius:7]
         fill:Hex(0x0B0D12, 0.72)];
    [self add:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(67, 115, 123, 78) cornerRadius:3]
         fill:Ink()];
    _screen = [self add:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(52, 101, 152, 97)
                                                   cornerRadius:9]
                   fill:nil];
    _screen.strokeColor = Ink().CGColor;
    _screen.lineWidth = 8;
    [self add:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(29, 201, 198, 13) cornerRadius:5]
         fill:Ink()];

    UIBezierPath* pad = [UIBezierPath bezierPath];
    [pad moveToPoint:CGPointMake(98, 131)];
    [pad addCurveToPoint:CGPointMake(158, 131) controlPoint1:CGPointMake(108, 127)
           controlPoint2:CGPointMake(148, 127)];
    [pad addCurveToPoint:CGPointMake(170, 174) controlPoint1:CGPointMake(165, 137)
           controlPoint2:CGPointMake(170, 160)];
    [pad addCurveToPoint:CGPointMake(156, 180) controlPoint1:CGPointMake(170, 183)
           controlPoint2:CGPointMake(162, 186)];
    [pad addLineToPoint:CGPointMake(147, 171)];
    [pad addCurveToPoint:CGPointMake(109, 171) controlPoint1:CGPointMake(142, 166)
           controlPoint2:CGPointMake(114, 166)];
    [pad addLineToPoint:CGPointMake(100, 180)];
    [pad addCurveToPoint:CGPointMake(86, 174) controlPoint1:CGPointMake(94, 186)
           controlPoint2:CGPointMake(86, 183)];
    [pad addCurveToPoint:CGPointMake(98, 131) controlPoint1:CGPointMake(86, 160)
           controlPoint2:CGPointMake(91, 137)];
    [pad closePath];
    _pad = [CAShapeLayer layer];
    _pad.frame = _art.bounds;
    _pad.path = pad.CGPath;
    _pad.fillColor = Lime().CGColor;
    UIBezierPath* keys = [UIBezierPath bezierPathWithRoundedRect:CGRectMake(108, 138, 6, 20) cornerRadius:2];
    [keys appendPath:[UIBezierPath bezierPathWithRoundedRect:CGRectMake(101, 145, 20, 6) cornerRadius:2]];
    [keys appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(134, 149, 11, 11)]];
    [keys appendPath:[UIBezierPath bezierPathWithOvalInRect:CGRectMake(144, 138, 11, 11)]];
    CAShapeLayer* ink = [CAShapeLayer layer];
    ink.path = keys.CGPath;
    ink.fillColor = Ink().CGColor;
    [_pad addSublayer:ink];
    [_art addSublayer:_pad];
  }
  return self;
}

- (CAShapeLayer*)add:(UIBezierPath*)path fill:(UIColor*)fill {
  CAShapeLayer* layer = [CAShapeLayer layer];
  layer.path = path.CGPath;
  layer.fillColor = fill.CGColor;
  [_art addSublayer:layer];
  return layer;
}

- (void)layoutSubviews {
  [super layoutSubviews];
  const CGFloat scale = CGRectGetWidth(self.bounds) / 256;
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  _art.position = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
  _art.transform = CATransform3DMakeScale(scale, scale, 1);
  [CATransaction commit];
}

// The screen's frame draws itself, then the controller drops in.
- (void)animateIn {
  CABasicAnimation* draw = [CABasicAnimation animationWithKeyPath:@"strokeEnd"];
  draw.fromValue = @0;
  draw.toValue = @1;
  draw.duration = 0.6;
  draw.beginTime = CACurrentMediaTime() + 0.2;
  draw.fillMode = kCAFillModeBackwards;
  draw.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseInEaseOut];
  [_screen addAnimation:draw forKey:@"draw"];
  CASpringAnimation* drop = [CASpringAnimation animationWithKeyPath:@"transform.scale"];
  drop.fromValue = @0;
  drop.toValue = @1;
  drop.damping = 11;
  drop.stiffness = 190;
  drop.beginTime = CACurrentMediaTime() + 0.6;
  drop.duration = drop.settlingDuration;
  drop.fillMode = kCAFillModeBackwards;
  [_pad addAnimation:drop forKey:@"drop"];
}
@end

// MARK: - Goal

// A goal seen from an angle. The net shakes when the game starts.
@interface GoalView : UIView
- (void)shake;
@end

@implementation GoalView {
  CAShapeLayer* _grass;
  CAShapeLayer* _lines;
  CAShapeLayer* _net;
  CAShapeLayer* _frame;
  CAGradientLayer* _fade;
}

- (instancetype)initWithFrame:(CGRect)frame {
  if ((self = [super initWithFrame:frame])) {
    self.userInteractionEnabled = NO;
    _grass = [self shape];
    _grass.fillColor = Hex(0x14221C).CGColor;
    _lines = [self shape];
    _lines.fillColor = nil;
    _lines.strokeColor = Hex(0x4A5C55).CGColor;
    _lines.lineWidth = 4;
    _net = [self shape];
    _net.fillColor = nil;
    _net.strokeColor = Hex(0x3A4358).CGColor;
    _net.lineWidth = 1.5;
    _frame = [self shape];
    _frame.fillColor = nil;
    _frame.strokeColor = Lime().CGColor;
    _frame.lineWidth = 8;
    _frame.lineJoin = kCALineJoinRound;
    _frame.lineCap = kCALineCapRound;
    _fade = [CAGradientLayer layer];
    _fade.colors = @[ (id)UIColor.clearColor.CGColor, (id)UIColor.blackColor.CGColor ];
    _fade.locations = @[ @0.56, @0.74 ];
    _fade.startPoint = CGPointMake(0, 0.5);
    _fade.endPoint = CGPointMake(1, 0.5);
    self.layer.mask = _fade;
  }
  return self;
}

- (CAShapeLayer*)shape {
  CAShapeLayer* layer = [CAShapeLayer layer];
  [self.layer addSublayer:layer];
  return layer;
}

// A point in the goal mouth, seen from an angle: across and down run from 0 to 1.
- (CGPoint)across:(CGFloat)across down:(CGFloat)down {
  const CGSize size = self.bounds.size;
  const CGFloat top = 0.31 - 0.13 * across, bottom = 0.72 + 0.11 * across;
  return CGPointMake(size.width * (0.68 + 0.38 * across), size.height * (top + (bottom - top) * down));
}

// The net, pushed out around the point where the ball lands.
- (CGPathRef)netWithBulge:(CGFloat)bulge CF_RETURNS_NOT_RETAINED {
  constexpr int kAcross = 14, kDown = 9, kSteps = 18;
  const auto point = [&](CGFloat across, CGFloat down) {
    CGPoint at = [self across:across down:down];
    const CGFloat dx = (across - 0.42) / 0.26, dy = (down - 0.42) / 0.30;
    const CGFloat push = bulge * std::exp(-(dx * dx + dy * dy));
    at.x += push * 0.55;
    at.y -= push;
    return at;
  };
  UIBezierPath* path = [UIBezierPath bezierPath];
  for (int i = 1; i < kAcross; ++i) {
    [path moveToPoint:point(CGFloat(i) / kAcross, 0)];
    for (int step = 1; step <= kSteps; ++step) {
      [path addLineToPoint:point(CGFloat(i) / kAcross, CGFloat(step) / kSteps)];
    }
  }
  for (int i = 1; i < kDown; ++i) {
    [path moveToPoint:point(0, CGFloat(i) / kDown)];
    for (int step = 1; step <= kSteps; ++step) {
      [path addLineToPoint:point(CGFloat(step) / kSteps, CGFloat(i) / kDown)];
    }
  }
  return path.CGPath;
}

- (void)layoutSubviews {
  [super layoutSubviews];
  [CATransaction begin];
  [CATransaction setDisableActions:YES];
  const CGSize size = self.bounds.size;
  _fade.frame = self.bounds;
  const CGPoint left = [self across:0 down:1], right = [self across:1 down:1];
  // The goal line runs on past both posts.
  const CGFloat slope = (right.y - left.y) / (right.x - left.x);
  const CGPoint start = CGPointMake(-20, left.y - slope * (left.x + 20));
  const CGPoint end = CGPointMake(size.width + 20, left.y + slope * (size.width + 20 - left.x));
  UIBezierPath* grass = [UIBezierPath bezierPath];
  [grass moveToPoint:start];
  [grass addLineToPoint:end];
  [grass addLineToPoint:CGPointMake(size.width + 20, size.height + 20)];
  [grass addLineToPoint:CGPointMake(-20, size.height + 20)];
  [grass closePath];
  _grass.path = grass.CGPath;
  UIBezierPath* lines = [UIBezierPath bezierPath];
  [lines moveToPoint:start];
  [lines addLineToPoint:end];
  [lines moveToPoint:CGPointMake(size.width * 0.60, left.y - slope * (left.x - size.width * 0.60))];
  [lines addLineToPoint:CGPointMake(size.width * 0.52, size.height * 0.88)];
  [lines addLineToPoint:CGPointMake(size.width * 1.02, size.height * 1.06)];
  _lines.path = lines.CGPath;
  UIBezierPath* posts = [UIBezierPath bezierPath];
  [posts moveToPoint:left];
  [posts addLineToPoint:[self across:0 down:0]];
  [posts addLineToPoint:[self across:1 down:0]];
  [posts addLineToPoint:right];
  _frame.path = posts.CGPath;
  _net.path = [self netWithBulge:0];
  [CATransaction commit];
}

- (void)shake {
  NSMutableArray* frames = [NSMutableArray array];
  for (const CGFloat bulge : {0.0, 46.0, -20.0, 14.0, -6.0, 0.0}) {
    [frames addObject:(__bridge id)[self netWithBulge:bulge]];
  }
  CAKeyframeAnimation* wave = [CAKeyframeAnimation animationWithKeyPath:@"path"];
  wave.values = frames;
  wave.duration = 0.7;
  [_net addAnimation:wave forKey:@"shake"];
}
@end

// MARK: - Settings

@interface LauncherSettings : UIViewController
@end

@implementation LauncherSettings {
  UIStackView* _rows;
  UIScrollView* _scroll;
  UISegmentedControl* _tabs;
}

- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = Hex(0x11141B);
  self.view.tintColor = Lime();
  _tabs = [[UISegmentedControl alloc] initWithItems:@[ @"Graphics", @"Controller", @"About" ]];
  _tabs.selectedSegmentIndex = 0;
  [_tabs addTarget:self action:@selector(show) forControlEvents:UIControlEventValueChanged];
  UIButton* done = [UIButton buttonWithType:UIButtonTypeSystem];
  [done setTitle:@"Done" forState:UIControlStateNormal];
  done.titleLabel.font = [UIFont preferredFontForTextStyle:UIFontTextStyleHeadline];
  [done addTarget:self action:@selector(close) forControlEvents:UIControlEventTouchUpInside];
  _scroll = [UIScrollView new];
  _scroll.alwaysBounceVertical = YES;
  _rows = [UIStackView new];
  _rows.axis = UILayoutConstraintAxisVertical;
  _rows.spacing = 6;
  [_scroll addSubview:_rows];
  for (UIView* view in @[ _tabs, done, _scroll, _rows ]) {
    view.translatesAutoresizingMaskIntoConstraints = NO;
    if (view != _rows) {
      [self.view addSubview:view];
    }
  }
  UILayoutGuide* safe = self.view.safeAreaLayoutGuide;
  [NSLayoutConstraint activateConstraints:@[
    [_tabs.topAnchor constraintEqualToAnchor:safe.topAnchor constant:14],
    [_tabs.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:22],
    [_tabs.widthAnchor constraintLessThanOrEqualToConstant:380],
    [done.leadingAnchor constraintGreaterThanOrEqualToAnchor:_tabs.trailingAnchor constant:16],
    [done.centerYAnchor constraintEqualToAnchor:_tabs.centerYAnchor],
    [done.heightAnchor constraintGreaterThanOrEqualToConstant:44],
    [done.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-22],
    [_scroll.topAnchor constraintEqualToAnchor:_tabs.bottomAnchor constant:10],
    [_scroll.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:22],
    [_scroll.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-22],
    [_scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    [_rows.topAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.topAnchor],
    [_rows.bottomAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.bottomAnchor constant:-22],
    [_rows.leadingAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.leadingAnchor],
    // Room for the switches' own shadow, which the scroll view would cut off.
    [_rows.trailingAnchor constraintEqualToAnchor:_scroll.contentLayoutGuide.trailingAnchor constant:-8],
    [_rows.widthAnchor constraintEqualToAnchor:_scroll.frameLayoutGuide.widthAnchor constant:-8],
  ]];
  for (NSNotificationName name in @[ GCControllerDidConnectNotification,
                                     GCControllerDidDisconnectNotification ]) {
    [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(show) name:name object:nil];
  }
  [self show];
}

- (void)close {
  [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)show {
  for (UIView* row in _rows.arrangedSubviews) {
    [row removeFromSuperview];
  }
  NSArray<UIView*>* rows = nil;
  if (_tabs.selectedSegmentIndex == 0) {
    rows = port_settings::GraphicsRows(NO);
  } else if (_tabs.selectedSegmentIndex == 1) {
    rows = port_settings::ControllerRows(NO);
  } else {
    UIButton* visit = [UIButton buttonWithType:UIButtonTypeSystem];
    [visit setTitle:@"Open" forState:UIControlStateNormal];
    [visit addAction:[UIAction actionWithHandler:^(UIAction*) { OpenSite(); }]
        forControlEvents:UIControlEventTouchUpInside];
    rows = @[
      port_settings::Row(@"PortLibrary.com", @"Download more iPhone and iPad ports.", visit),
      port_settings::Note(@"The Xbox 360 game, recompiled to native ARM64 for iPhone and iPad. The app includes no disc image, and you need your own copy of the game."),
      port_settings::Note(@"Built with ReXGlue, the XeniOS renderer and Xenia, on the iOS recipe by ibuhs."),
      port_settings::Note(@"Not affiliated with or endorsed by EA SPORTS, Electronic Arts, FIFA or Microsoft. All names belong to their owners."),
    ];
  }
  for (UIView* row in rows) {
    [_rows addArrangedSubview:row];
  }
  _scroll.contentOffset = CGPointZero;
}
@end

// Runs its action at once for VoiceOver, Voice Control and other assistive presses, which otherwise
// arrive as an imitated touch that the launcher's own run loop can miss.
@interface LauncherButton : UIButton
@end

@implementation LauncherButton
- (BOOL)accessibilityActivate {
  if (!self.enabled) {
    return NO;
  }
  [self sendActionsForControlEvents:UIControlEventTouchUpInside];
  return YES;
}
@end

// MARK: - Launcher

@interface LauncherController : UIViewController <UIDocumentPickerDelegate>
@property(nonatomic) NSURL* documents;
@property(nonatomic) NSURL* chosen;
@property(nonatomic) BOOL finished;
@end

@implementation LauncherController {
  GoalView* _goal;
  PortMarkView* _mark;
  UIStackView* _column;
  UIView* _footer;
  UILabel* _status;
  UIView* _dot;
  UIProgressView* _progress;
  UIButton* _play;
  UIButton* _load;
  UIButton* _settings;
  NSURL* _disc;
  BOOL _busy;
  BOOL _introDone;
  UIView* _intro;
  PortMarkView* _introMark;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
  return UIInterfaceOrientationMaskLandscape;
}
- (BOOL)prefersStatusBarHidden { return YES; }
- (BOOL)prefersHomeIndicatorAutoHidden { return YES; }

- (UIButton*)button:(NSString*)title icon:(NSString*)icon action:(SEL)action {
  UIButton* button = [LauncherButton buttonWithConfiguration:UIButtonConfiguration.filledButtonConfiguration
                                         primaryAction:nil];
  [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
  [button.heightAnchor constraintEqualToConstant:52].active = YES;
  [button setContentCompressionResistancePriority:UILayoutPriorityRequired - 1
                                          forAxis:UILayoutConstraintAxisHorizontal];
  [self style:button title:title icon:icon primary:NO];
  return button;
}

- (void)style:(UIButton*)button title:(NSString*)title icon:(NSString*)icon primary:(BOOL)primary {
  UIButtonConfiguration* look = UIButtonConfiguration.filledButtonConfiguration;
  look.attributedTitle = [[NSAttributedString alloc]
      initWithString:title
          attributes:@{NSFontAttributeName : [UIFont systemFontOfSize:17 weight:UIFontWeightBold]}];
  look.image = [UIImage systemImageNamed:icon
                       withConfiguration:[UIImageSymbolConfiguration
                                             configurationWithPointSize:15 weight:UIImageSymbolWeightBold]];
  look.imagePadding = 8;
  look.titleLineBreakMode = NSLineBreakByTruncatingTail;
  look.baseBackgroundColor = primary ? Lime() : Hex(0x1C2230);
  look.baseForegroundColor = primary ? Ink() : Text();
  look.background.cornerRadius = 14;
  look.contentInsets = NSDirectionalEdgeInsetsMake(0, primary ? 30 : 20, 0, primary ? 30 : 20);
  button.configuration = look;
  button.accessibilityLabel = title;
}

- (void)viewDidLoad {
  [super viewDidLoad];
  self.view.backgroundColor = Ink();
  self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;

  _goal = [GoalView new];
  _mark = [PortMarkView new];
  UILabel* by = [UILabel new];
  by.text = @"Exclusive by PortLibrary.com";
  by.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
  by.textColor = Lime();
  UIStackView* brand = [[UIStackView alloc] initWithArrangedSubviews:@[ _mark, by ]];
  brand.spacing = 10;
  brand.alignment = UIStackViewAlignmentCenter;

  UILabel* title = [UILabel new];
  title.text = @"FIFA 17";
  title.font = Wide(56, UIFontWeightBlack);
  title.textColor = Text();
  title.adjustsFontSizeToFitWidth = YES;
  title.minimumScaleFactor = 0.6;
  title.accessibilityTraits |= UIAccessibilityTraitHeader;

  _dot = [UIView new];
  _dot.layer.cornerRadius = 4;
  _status = [UILabel new];
  _status.font = [UIFont preferredFontForTextStyle:UIFontTextStyleSubheadline];
  _status.textColor = Muted();
  _status.numberOfLines = 3;
  UIStackView* status = [[UIStackView alloc] initWithArrangedSubviews:@[ _dot, _status ]];
  status.spacing = 9;
  status.alignment = UIStackViewAlignmentCenter;
  _progress = [[UIProgressView alloc] initWithProgressViewStyle:UIProgressViewStyleDefault];
  _progress.progressTintColor = Lime();
  _progress.trackTintColor = Hex(0x1C2230);
  _progress.hidden = YES;

  _play = [self button:@"Play" icon:@"play.fill" action:@selector(play)];
  _load = [self button:@"Load ISO" icon:@"opticaldisc" action:@selector(load)];
  _settings = [self button:@"Settings" icon:@"slider.horizontal.3" action:@selector(openSettings)];
  UIStackView* actions = [[UIStackView alloc] initWithArrangedSubviews:@[ _play, _load, _settings ]];
  actions.spacing = 10;

  _column = [[UIStackView alloc] initWithArrangedSubviews:@[ brand, title, status, _progress, actions ]];
  _column.axis = UILayoutConstraintAxisVertical;
  _column.alignment = UIStackViewAlignmentLeading;
  _column.spacing = 10;
  [_column setCustomSpacing:4 afterView:title];
  [_column setCustomSpacing:22 afterView:status];
  [_column setCustomSpacing:22 afterView:_progress];

  UIButton* more = [UIButton buttonWithType:UIButtonTypeSystem];
  [more setTitle:@"Download more ports at PortLibrary.com" forState:UIControlStateNormal];
  more.tintColor = Text();
  more.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
  [more addAction:[UIAction actionWithHandler:^(UIAction*) { OpenSite(); }]
      forControlEvents:UIControlEventTouchUpInside];
  UILabel* version = [UILabel new];
  version.text = [NSString
      stringWithFormat:@"Version %@",
                       [NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleShortVersionString"] ?: @"0.1"];
  version.font = [UIFont systemFontOfSize:12];
  version.textColor = Muted();
  UIStackView* footer = [[UIStackView alloc] initWithArrangedSubviews:@[ more, version ]];
  footer.distribution = UIStackViewDistributionEqualSpacing;
  footer.alignment = UIStackViewAlignmentCenter;
  _footer = footer;

  for (UIView* view in @[ _goal, _column, _footer ]) {
    view.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:view];
  }
  UILayoutGuide* safe = self.view.safeAreaLayoutGuide;
  // A definite width: a window can start tiny (iPad, Mac), and text that may wrap would keep the
  // narrow size it was first measured at.
  NSLayoutConstraint* wide = [_column.widthAnchor constraintEqualToConstant:560];
  wide.priority = UILayoutPriorityDefaultHigh + 1;
  NSLayoutConstraint* inside = [_column.trailingAnchor constraintLessThanOrEqualToAnchor:safe.trailingAnchor constant:-28];
  inside.priority = UILayoutPriorityRequired - 1;
  [NSLayoutConstraint activateConstraints:@[
    wide, inside, [status.widthAnchor constraintEqualToAnchor:_column.widthAnchor],
    [_goal.topAnchor constraintEqualToAnchor:self.view.topAnchor],
    [_goal.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
    [_goal.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
    [_goal.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
    [_mark.widthAnchor constraintEqualToConstant:26],
    [_mark.heightAnchor constraintEqualToConstant:26],
    [_dot.widthAnchor constraintEqualToConstant:8],
    [_dot.heightAnchor constraintEqualToConstant:8],
    [_progress.widthAnchor constraintEqualToConstant:360],
    [_column.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:28],
    [_column.centerYAnchor constraintEqualToAnchor:safe.centerYAnchor constant:-14],
    [_footer.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:28],
    [_footer.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-28],
    [_footer.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-6],
    [_footer.heightAnchor constraintEqualToConstant:44],
  ]];

  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(listenToControllers)
                                             name:GCControllerDidConnectNotification object:nil];
  // The player may have added the image in Files or Finder meanwhile.
  [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(findDisc)
                                             name:UIApplicationDidBecomeActiveNotification object:nil];
  [self listenToControllers];
  [self showStatus:@"Checking for your disc image" color:Muted()];
  [self findDisc];
  [self buildIntro];
}

// MARK: Intro

- (void)buildIntro {
  _intro = [[UIView alloc] initWithFrame:self.view.bounds];
  _intro.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  _intro.backgroundColor = Ink();
  _intro.isAccessibilityElement = YES;
  _intro.accessibilityLabel = @"PortLibrary.com";
  [_intro addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self
                                                                       action:@selector(endIntro)]];
  _introMark = [[PortMarkView alloc] initWithFrame:CGRectMake(0, 0, 92, 92)];
  [_intro addSubview:_introMark];
  [self.view addSubview:_intro];
  _mark.alpha = 0;
}

- (void)viewDidAppear:(BOOL)animated {
  [super viewDidAppear:animated];
  if (!_intro || _introMark.tag) {
    return;
  }
  _introMark.tag = 1;
  const CGPoint middle = CGPointMake(CGRectGetMidX(_intro.bounds), CGRectGetMidY(_intro.bounds));
  UILabel* word = [UILabel new];
  NSMutableAttributedString* name = [[NSMutableAttributedString alloc]
      initWithString:@"PortLibrary"
          attributes:@{NSFontAttributeName : Wide(34, UIFontWeightBlack),
                       NSForegroundColorAttributeName : Text()}];
  [name appendAttributedString:[[NSAttributedString alloc]
                                   initWithString:@".com"
                                       attributes:@{NSFontAttributeName : Wide(34, UIFontWeightBlack),
                                                    NSForegroundColorAttributeName : Lime()}]];
  word.attributedText = name;
  [word sizeToFit];
  const CGFloat gap = 20, width = CGRectGetWidth(word.bounds);
  const CGFloat start = middle.x - (92 + gap + width) / 2;
  // The word slides out from behind the mark.
  UIView* slot = [[UIView alloc]
      initWithFrame:CGRectMake(start + 92 + gap, middle.y - 30, width + 4, 60)];
  slot.clipsToBounds = YES;
  word.frame = CGRectMake(0, 0, width, 60);
  [slot addSubview:word];
  [_intro insertSubview:slot belowSubview:_introMark];

  if (UIAccessibilityIsReduceMotionEnabled()) {
    _introMark.center = CGPointMake(start + 46, middle.y);
    [self performSelector:@selector(endIntro) withObject:nil afterDelay:1.0];
    return;
  }
  _introMark.center = middle;
  _introMark.transform = CGAffineTransformMakeScale(0.4, 0.4);
  _introMark.alpha = 0;
  word.transform = CGAffineTransformMakeTranslation(-width - 10, 0);
  [_introMark animateIn];
  [UIView animateWithDuration:0.6 delay:0 usingSpringWithDamping:0.62 initialSpringVelocity:0
                      options:UIViewAnimationOptionAllowUserInteraction animations:^{
    self->_introMark.transform = CGAffineTransformIdentity;
    self->_introMark.alpha = 1;
  } completion:nil];
  [UIView animateWithDuration:0.6 delay:1.0 usingSpringWithDamping:0.86 initialSpringVelocity:0
                      options:UIViewAnimationOptionAllowUserInteraction animations:^{
    self->_introMark.center = CGPointMake(start + 46, middle.y);
    word.transform = CGAffineTransformIdentity;
  } completion:nil];
  [self performSelector:@selector(endIntro) withObject:nil afterDelay:2.5];
}

// The intro's mark flies to its place in the launcher.
- (void)endIntro {
  [NSObject cancelPreviousPerformRequestsWithTarget:self selector:@selector(endIntro) object:nil];
  if (_introDone) {
    return;
  }
  _introDone = YES;
  [self.view layoutIfNeeded];
  UIView* intro = _intro;
  PortMarkView* flying = _introMark;
  const CGRect target = [_mark convertRect:_mark.bounds toView:self.view];
  flying.center = flying.layer.presentationLayer ? flying.layer.presentationLayer.position : flying.center;
  [self.view addSubview:flying];
  NSArray<UIView*>* parts = [_column.arrangedSubviews arrayByAddingObject:_footer];
  for (UIView* part in parts) {
    part.alpha = 0;
    part.transform = CGAffineTransformMakeTranslation(0, 14);
  }
  [UIView animateWithDuration:0.55 delay:0 usingSpringWithDamping:0.9 initialSpringVelocity:0
                      options:0 animations:^{
    intro.alpha = 0;
    flying.transform = CGAffineTransformMakeScale(26.0 / 92, 26.0 / 92);
    flying.center = CGPointMake(CGRectGetMidX(target), CGRectGetMidY(target) - 0);
  } completion:^(BOOL) {
    self->_mark.alpha = 1;
    [flying removeFromSuperview];
    [intro removeFromSuperview];
    self->_intro = nil;
    UIAccessibilityPostNotification(UIAccessibilityScreenChangedNotification, self->_play);
  }];
  NSTimeInterval delay = 0.15;
  for (UIView* part in parts) {
    [UIView animateWithDuration:0.45 delay:delay options:UIViewAnimationOptionCurveEaseOut |
                                                         UIViewAnimationOptionAllowUserInteraction
                     animations:^{
      part.alpha = 1;
      part.transform = CGAffineTransformIdentity;
    } completion:nil];
    delay += 0.05;
  }
}

// MARK: Disc

- (void)showStatus:(NSString*)text color:(UIColor*)color {
  _status.text = text;
  _dot.backgroundColor = color;
}

- (void)refreshButtons {
  const BOOL ready = _disc != nil;
  [self style:_play title:@"Play" icon:@"play.fill" primary:ready];
  [self style:_load title:ready ? @"Change ISO" : @"Load ISO" icon:@"opticaldisc" primary:!ready];
  _play.enabled = ready && !_busy;
  _load.enabled = !_busy;
}

- (void)findDisc {
  if (_busy || _finished) {
    return;
  }
  _busy = YES;
  [self refreshButtons];
  NSURL* documents = _documents;
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    const DiscCheck check = FindDisc(documents);
    dispatch_async(dispatch_get_main_queue(), ^{
      self->_busy = NO;
      self->_disc = check.state == DiscState::kReady ? check.url : nil;
      [self showStatus:check.message
                 color:self->_disc ? Lime()
                                   : check.state == DiscState::kMissing ? Muted() : UIColor.systemOrangeColor];
      [self refreshButtons];
    });
  });
}

- (void)load {
  UTType* iso = [UTType typeWithFilenameExtension:@"iso"];
  NSMutableArray<UTType*>* types = [NSMutableArray arrayWithObjects:UTTypeDiskImage, UTTypeData, nil];
  if (iso) {
    [types insertObject:iso atIndex:0];
  }
  UIDocumentPickerViewController* picker =
      [[UIDocumentPickerViewController alloc] initForOpeningContentTypes:types asCopy:NO];
  picker.delegate = self;
  // The system can take a few seconds to bring up Files.
  NSString* text = _status.text;
  UIColor* color = _dot.backgroundColor;
  _load.enabled = NO;
  [self showStatus:@"Opening Files" color:Muted()];
  [self presentViewController:picker animated:YES completion:^{
    [self showStatus:text color:color];
    [self refreshButtons];
  }];
}

- (void)documentPicker:(UIDocumentPickerViewController*)controller
    didPickDocumentsAtURLs:(NSArray<NSURL*>*)urls {
  if (urls.firstObject) {
    [self import:urls.firstObject];
  }
}

// Checks the image where it is, then copies it into the app. On the phone's own storage the copy
// shares the original's blocks, so it takes no time and no space.
- (void)import:(NSURL*)source {
  _busy = YES;
  [self refreshButtons];
  [self showStatus:@"Checking the disc image" color:Muted()];
  UIApplication.sharedApplication.idleTimerDisabled = YES;
  NSURL* target = [_documents URLByAppendingPathComponent:kDiscName];
  NSURL* partial = [_documents URLByAppendingPathComponent:@".FIFA 17.importing"];
  dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^{
    const BOOL scoped = [source startAccessingSecurityScopedResource];
    __block DiscCheck check;
    __block NSError* failure = nil;
    NSError* coordination = nil;
    [[NSFileCoordinator new] coordinateReadingItemAtURL:source options:0 error:&coordination
                                             byAccessor:^(NSURL* file) {
      check = CheckDisc(file);
      if (check.state != DiscState::kReady ||
          [file.URLByResolvingSymlinksInPath.path isEqualToString:target.URLByResolvingSymlinksInPath.path]) {
        return;
      }
      NSFileManager* files = NSFileManager.defaultManager;
      const uint64_t total = [files attributesOfItemAtPath:file.path error:nil].fileSize;
      dispatch_source_t timer = dispatch_source_create(DISPATCH_SOURCE_TYPE_TIMER, 0, 0, dispatch_get_main_queue());
      dispatch_source_set_timer(timer, DISPATCH_TIME_NOW, NSEC_PER_SEC / 4, NSEC_PER_SEC / 20);
      dispatch_source_set_event_handler(timer, ^{
        const uint64_t done = [NSFileManager.defaultManager attributesOfItemAtPath:partial.path error:nil].fileSize;
        self->_progress.hidden = NO;
        self->_progress.progress = total ? float(double(done) / double(total)) : 0;
        [self showStatus:[NSString stringWithFormat:@"Copying %.1f of %.1f GB. Keep the app open.",
                                                    double(done) / 1e9, double(total) / 1e9]
                   color:Lime()];
      });
      dispatch_resume(timer);
      [files removeItemAtURL:partial error:nil];
      NSError* error = nil;
      if ([files copyItemAtURL:file toURL:partial error:&error]) {
        [files removeItemAtURL:target error:nil];
        [files moveItemAtURL:partial toURL:target error:&error];
      }
      if (error) {
        [files removeItemAtURL:partial error:nil];
      }
      failure = error;
      dispatch_source_cancel(timer);
    }];
    if (scoped) {
      [source stopAccessingSecurityScopedResource];
    }
    NSError* error = failure ?: coordination;
    dispatch_async(dispatch_get_main_queue(), ^{
      UIApplication.sharedApplication.idleTimerDisabled = NO;
      self->_progress.hidden = YES;
      self->_busy = NO;
      if (error) {
        const BOOL full = error.code == NSFileWriteOutOfSpaceError;
        [self showStatus:full ? @"Not enough space. The disc image needs about 9 GB free."
                              : [@"The disc image could not be copied. " stringByAppendingString:error.localizedDescription]
                   color:UIColor.systemOrangeColor];
        [self refreshButtons];
      } else if (check.state != DiscState::kReady) {
        [self showStatus:check.message color:UIColor.systemOrangeColor];
        [self refreshButtons];
      } else {
        [self findDisc];
      }
    });
  });
}

// MARK: Actions

- (void)openSettings {
  LauncherSettings* settings = [LauncherSettings new];
  settings.modalPresentationStyle = UIModalPresentationPageSheet;
  settings.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
  [self presentViewController:settings animated:YES completion:nil];
}

- (void)listenToControllers {
  __weak LauncherController* weakSelf = self;
  for (GCController* pad in GCController.controllers) {
    pad.extendedGamepad.buttonA.pressedChangedHandler = ^(GCControllerButtonInput*, float, BOOL pressed) {
      if (pressed) {
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf controllerPlay]; });
      }
    };
  }
}

- (void)controllerPlay {
  if (!_introDone) {
    [self endIntro];
  } else if (!self.presentedViewController && _play.enabled) {
    [self play];
  }
}

- (void)play {
  if (!_disc || _chosen) {
    return;
  }
  _chosen = _disc;
  for (GCController* pad in GCController.controllers) {
    pad.extendedGamepad.buttonA.pressedChangedHandler = nil;
  }
  [[[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleHeavy] impactOccurred];
  self.view.userInteractionEnabled = NO;
  const BOOL still = UIAccessibilityIsReduceMotionEnabled();
  if (!still) {
    [_goal shake];
  }
  UIView* black = [[UIView alloc] initWithFrame:self.view.bounds];
  black.backgroundColor = UIColor.blackColor;
  black.alpha = 0;
  [self.view addSubview:black];
  [UIView animateWithDuration:0.35 delay:still ? 0 : 0.4 options:0
                   animations:^{ black.alpha = 1; }
                   completion:^(BOOL) { self.finished = YES; }];
}
@end

NSURL* RunLauncher(NSURL* documents) {
  // Both modes, so that scrolling and sliders keep working inside this loop.
  const auto pump = [] {
    @autoreleasepool {
      CFRunLoopRunInMode(kCFRunLoopDefaultMode, 0.01, true);
      CFRunLoopRunInMode((__bridge CFStringRef)UITrackingRunLoopMode, 0.002, true);
    }
  };
  UIWindowScene* scene = nil;
  while (!scene) {
    for (UIScene* candidate in UIApplication.sharedApplication.connectedScenes) {
      if ([candidate isKindOfClass:UIWindowScene.class]) {
        scene = (UIWindowScene*)candidate;
      }
    }
    pump();
  }
  LauncherController* launcher = [LauncherController new];
  launcher.documents = documents;
  UIWindow* window = [[UIWindow alloc] initWithWindowScene:scene];
  window.rootViewController = launcher;
  window.tintColor = Lime();
  [window makeKeyAndVisible];
  while (!launcher.finished) {
    pump();
  }
  [NSNotificationCenter.defaultCenter removeObserver:launcher];
  window.hidden = YES;
  window.windowScene = nil;
  return launcher.chosen;
}
