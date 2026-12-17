#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "Shared/ICursorIPC.h"

static NSString * const kStyleKey = @"icursor.injected.style";
static NSString * const kSizeKey = @"icursor.injected.size";
static NSString * const kColorKey = @"icursor.injected.color";
static NSString * const kShadowKey = @"icursor.injected.shadow";
static const void *kCursorLayerKey = &kCursorLayerKey;
static const void *kClickRecognizerKey = &kClickRecognizerKey;

@interface ICursorRuntime : NSObject
+ (instancetype)shared;
- (void)installInWindow:(UIWindow *)window;
- (NSString *)styleName;
- (CGFloat)cursorSize;
- (UIColor *)cursorColor;
- (BOOL)shadowEnabled;
- (void)refresh;
@end

@interface ICursorPointerDelegate : NSObject <UIPointerInteractionDelegate>
@end

@interface ICursorPassthroughView : UIView
@property(nonatomic, copy) void (^layoutCallback)(void);
@end

@interface ICursorOverlayController : UIViewController
@end

@implementation ICursorRuntime {
    NSMapTable<UIWindow *, UIPointerInteraction *> *_interactions;
    NSMapTable<UIWindow *, ICursorOverlayController *> *_overlayControllers;
}
+ (instancetype)shared {
    static ICursorRuntime *value;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ value = [ICursorRuntime new]; });
    return value;
}
- (instancetype)init {
    self = [super init];
    if (self) {
        _interactions = [NSMapTable weakToStrongObjectsMapTable];
        _overlayControllers = [NSMapTable weakToStrongObjectsMapTable];
        NSUserDefaults *d = NSUserDefaults.standardUserDefaults;
        if (![d objectForKey:kStyleKey]) [d setInteger:0 forKey:kStyleKey];
        if (![d objectForKey:kSizeKey]) [d setDouble:34 forKey:kSizeKey];
        if (![d objectForKey:kColorKey]) [d setObject:@[@0.18, @0.48, @0.96, @1.0] forKey:kColorKey];
        if (![d objectForKey:kShadowKey]) [d setBool:YES forKey:kShadowKey];
    }
    return self;
}
- (NSString *)styleName {
    NSArray *names = @[@"macOS", @"Windows", @"Classic"];
    NSInteger i = [NSUserDefaults.standardUserDefaults integerForKey:kStyleKey];
    return names[MAX(0, MIN(i, 2))];
}
- (CGFloat)cursorSize {
    CGFloat v = [NSUserDefaults.standardUserDefaults doubleForKey:kSizeKey];
    return MAX(16, MIN(v > 0 ? v : 34, 88));
}
- (UIColor *)cursorColor {
    id stored = [NSUserDefaults.standardUserDefaults objectForKey:kColorKey];
    if (![stored isKindOfClass:NSArray.class]) {
        NSArray *fallback = @[@0.18, @0.48, @0.96, @1.0];
        [NSUserDefaults.standardUserDefaults setObject:fallback forKey:kColorKey];
        return [UIColor colorWithRed:0.18 green:0.48 blue:0.96 alpha:1.0];
    }
    NSArray *components = (NSArray *)stored;
    if (components.count != 4) return [UIColor colorWithRed:0.18 green:0.48 blue:0.96 alpha:1.0];
    for (id value in components) {
        if (![value isKindOfClass:NSNumber.class]) return [UIColor colorWithRed:0.18 green:0.48 blue:0.96 alpha:1.0];
    }
    return [UIColor colorWithRed:[components[0] doubleValue]
                           green:[components[1] doubleValue]
                            blue:[components[2] doubleValue]
                           alpha:[components[3] doubleValue]];
}
- (BOOL)shadowEnabled { return [NSUserDefaults.standardUserDefaults boolForKey:kShadowKey]; }
- (void)installInWindow:(UIWindow *)window {
    if (!window || window.hidden || window.windowLevel != UIWindowLevelNormal) return;
    if (!objc_getAssociatedObject(window, kClickRecognizerKey)) {
        UILongPressGestureRecognizer *press = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handlePointerPress:)];
        press.minimumPressDuration = 0;
        press.cancelsTouchesInView = NO;
        press.delaysTouchesBegan = NO;
        press.delaysTouchesEnded = NO;
        [window addGestureRecognizer:press];
        objc_setAssociatedObject(window, kClickRecognizerKey, press, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    }
    if (![_interactions objectForKey:window]) {
        ICursorPointerDelegate *delegate = [ICursorPointerDelegate new];
        UIPointerInteraction *interaction = [[UIPointerInteraction alloc] initWithDelegate:delegate];
        objc_setAssociatedObject(interaction, @selector(installInWindow:), delegate, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [window addInteraction:interaction];
        [_interactions setObject:interaction forKey:window];
        NSLog(@"[iCursorTweak] Pointer renderer attached to host window.");
    }
    if (![_overlayControllers objectForKey:window]) {
        ICursorOverlayController *controller = [ICursorOverlayController new];
        UIView *overlayView = controller.view;
        overlayView.frame = window.bounds;
        overlayView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        [window addSubview:overlayView];
        [_overlayControllers setObject:controller forKey:window];
        NSLog(@"[iCursorTweak] Floating controls attached inside host app window.");
    }
}
- (void)refresh {
    for (UIWindow *window in _interactions.keyEnumerator)
        [[_interactions objectForKey:window] invalidate];
}
- (void)handlePointerPress:(UILongPressGestureRecognizer *)gesture {
    UIWindow *window = gesture.view.window ?: (UIWindow *)gesture.view;
    if (![window isKindOfClass:UIWindow.class]) return;
    CAShapeLayer *cursor = objc_getAssociatedObject(window, kCursorLayerKey);
    if (!cursor || cursor.hidden) return;

    BOOL pressed = gesture.state == UIGestureRecognizerStateBegan;
    BOOL released = gesture.state == UIGestureRecognizerStateEnded ||
                    gesture.state == UIGestureRecognizerStateCancelled ||
                    gesture.state == UIGestureRecognizerStateFailed;
    if (!pressed && !released) return;

    CGFloat currentScale = 1.0;
    CALayer *presentation = cursor.presentationLayer;
    if (presentation) {
        currentScale = [[presentation valueForKeyPath:@"transform.scale"] doubleValue];
    } else {
        currentScale = [[cursor valueForKeyPath:@"transform.scale"] doubleValue];
    }
    if (currentScale < 0.01) currentScale = pressed ? 1.0 : 0.82;

    CGFloat targetScale = pressed ? 0.82 : 1.0;
    [cursor removeAnimationForKey:@"icursor.click.press"];
    CABasicAnimation *scale = [CABasicAnimation animationWithKeyPath:@"transform.scale"];
    scale.fromValue = @(currentScale);
    scale.toValue = @(targetScale);
    scale.duration = pressed ? 0.08 : 0.12;
    scale.timingFunction = [CAMediaTimingFunction functionWithName:kCAMediaTimingFunctionEaseOut];
    cursor.transform = CATransform3DMakeScale(targetScale, targetScale, 1.0);
    [cursor addAnimation:scale forKey:@"icursor.click.press"];
}

@end
@implementation ICursorPointerDelegate
- (UIBezierPath *)cursorPath {
    UIBezierPath *p = [UIBezierPath bezierPath];
    NSString *style = ICursorRuntime.shared.styleName;
    if ([style isEqualToString:@"Windows"]) {
        [p moveToPoint:CGPointMake(1, 1)]; [p addLineToPoint:CGPointMake(1, 30)];
        [p addLineToPoint:CGPointMake(8, 23)]; [p addLineToPoint:CGPointMake(13, 31)];
        [p addLineToPoint:CGPointMake(17, 29)]; [p addLineToPoint:CGPointMake(12, 20)];
        [p addLineToPoint:CGPointMake(25, 20)]; [p closePath];
    } else if ([style isEqualToString:@"Classic"]) {
        [p moveToPoint:CGPointMake(1, 1)]; [p addLineToPoint:CGPointMake(1, 30)];
        [p addLineToPoint:CGPointMake(9, 22)]; [p addLineToPoint:CGPointMake(14, 31)];
        [p addLineToPoint:CGPointMake(18, 29)]; [p addLineToPoint:CGPointMake(13, 20)];
        [p addLineToPoint:CGPointMake(26, 20)]; [p closePath];
    } else {
        [p moveToPoint:CGPointMake(1, 1)]; [p addLineToPoint:CGPointMake(1, 29)];
        [p addLineToPoint:CGPointMake(8, 22)]; [p addLineToPoint:CGPointMake(13, 31)];
        [p addLineToPoint:CGPointMake(16, 29)]; [p addLineToPoint:CGPointMake(11, 20)];
        [p addLineToPoint:CGPointMake(24, 20)]; [p closePath];
    }
    CGAffineTransform t = CGAffineTransformMakeScale(ICursorRuntime.shared.cursorSize / 32.0,
                                                      ICursorRuntime.shared.cursorSize / 32.0);
    [p applyTransform:t];
    return p;
}
- (void)updateCursorForInteraction:(UIPointerInteraction *)interaction point:(CGPoint)point {
    UIView *view = interaction.view;
    if (!view) return;
    CAShapeLayer *cursor = objc_getAssociatedObject(view, kCursorLayerKey);
    if (!cursor) {
        cursor = [CAShapeLayer layer];
        cursor.fillRule = kCAFillRuleNonZero;
        cursor.lineJoin = kCALineJoinRound;
        cursor.lineCap = kCALineCapRound;
        objc_setAssociatedObject(view, kCursorLayerKey, cursor, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        [view.layer addSublayer:cursor];
    }
    CGFloat size = ICursorRuntime.shared.cursorSize;
    UIBezierPath *path = [self cursorPath];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    cursor.frame = CGRectMake(point.x, point.y, size, size);
    cursor.path = path.CGPath;
    cursor.fillColor = ICursorRuntime.shared.cursorColor.CGColor;
    cursor.strokeColor = [UIColor colorWithWhite:0 alpha:0.65].CGColor;
    cursor.lineWidth = 0.7;
    cursor.shadowColor = UIColor.blackColor.CGColor;
    cursor.shadowOpacity = ICursorRuntime.shared.shadowEnabled ? 0.32 : 0;
    cursor.shadowRadius = ICursorRuntime.shared.shadowEnabled ? 4 : 0;
    cursor.shadowOffset = CGSizeMake(1, 2);
    cursor.hidden = NO;
    [CATransaction commit];
}
- (UIPointerRegion *)pointerInteraction:(UIPointerInteraction *)interaction
                         regionForRequest:(UIPointerRegionRequest *)request
                           defaultRegion:(UIPointerRegion *)defaultRegion {
    UIView *view = interaction.view;
    if (!view || CGRectIsEmpty(view.bounds)) return nil;
    [self updateCursorForInteraction:interaction point:request.location];
    return [UIPointerRegion regionWithRect:view.bounds identifier:@"icursor.injected.full-app"];
}
- (UIPointerStyle *)pointerInteraction:(UIPointerInteraction *)interaction styleForRegion:(UIPointerRegion *)region {
    return [UIPointerStyle hiddenPointerStyle];
}
- (void)pointerInteraction:(UIPointerInteraction *)interaction
              willExitRegion:(UIPointerRegion *)region
                    animator:(id<UIPointerInteractionAnimating>)animator {
    CAShapeLayer *cursor = objc_getAssociatedObject(interaction.view, kCursorLayerKey);
    cursor.hidden = YES;
}

@end

@implementation ICursorPassthroughView
- (void)layoutSubviews {
    [super layoutSubviews];
    if (self.layoutCallback) self.layoutCallback();
}
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}
@end

@implementation ICursorOverlayController {
    UIButton *_bubble;
    UIView *_panel;
    UISegmentedControl *_styles;
    UIColorWell *_colorWell;
    UISlider *_size;
    UISwitch *_shadow;
    CGPoint _bubbleCenter;
}
- (UILabel *)label:(NSString *)text {
    UILabel *v = [UILabel new];
    v.text = text;
    v.textColor = [UIColor colorWithWhite:1 alpha:0.86];
    v.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    return v;
}
- (void)viewDidLoad {
    [super viewDidLoad];
    ICursorPassthroughView *rootView = [[ICursorPassthroughView alloc] initWithFrame:UIScreen.mainScreen.bounds];
    self.view = rootView;
    self.view.backgroundColor = UIColor.clearColor;
    __weak ICursorOverlayController *weakSelf = self;
    rootView.layoutCallback = ^{ [weakSelf layoutControls]; };

    _panel = [UIView new];
    _panel.backgroundColor = [UIColor colorWithWhite:0.10 alpha:0.95];
    _panel.layer.cornerRadius = 18;
    _panel.layer.borderWidth = 1;
    _panel.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.18].CGColor;
    _panel.hidden = YES;
    [self.view addSubview:_panel];

    UILabel *headingLabel = [UILabel new];
    headingLabel.text = @"iCursor";
    headingLabel.textColor = UIColor.whiteColor;
    headingLabel.font = [UIFont systemFontOfSize:18 weight:UIFontWeightBold];
    UIButton *done = [UIButton buttonWithType:UIButtonTypeSystem];
    [done setTitle:@"Done" forState:UIControlStateNormal];
    [done addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    UIStackView *heading = [[UIStackView alloc] initWithArrangedSubviews:@[headingLabel, done]];
    heading.axis = UILayoutConstraintAxisHorizontal;
    heading.distribution = UIStackViewDistributionEqualSpacing;
    heading.alignment = UIStackViewAlignmentCenter;

    _styles = [[UISegmentedControl alloc] initWithItems:@[@"macOS", @"Windows", @"Classic"]];
    [_styles addTarget:self action:@selector(styleChanged:) forControlEvents:UIControlEventValueChanged];
    _size = [UISlider new]; _size.minimumValue = 16; _size.maximumValue = 88;
    [_size addTarget:self action:@selector(sizeChanged:) forControlEvents:UIControlEventValueChanged];
    _colorWell = [UIColorWell new];
    _colorWell.selectedColor = ICursorRuntime.shared.cursorColor;
    _colorWell.title = @"Choose";
    [_colorWell addTarget:self action:@selector(colorChanged:) forControlEvents:UIControlEventValueChanged];
    _shadow = [UISwitch new]; _shadow.onTintColor = UIColor.systemBlueColor;
    [_shadow addTarget:self action:@selector(shadowChanged:) forControlEvents:UIControlEventValueChanged];
    UIStackView *shadowRow = [[UIStackView alloc] initWithArrangedSubviews:@[[self label:@"Drop shadow"], _shadow]];
    shadowRow.axis = UILayoutConstraintAxisHorizontal;
    shadowRow.distribution = UIStackViewDistributionEqualSpacing;
    shadowRow.alignment = UIStackViewAlignmentCenter;

    UIStackView *stack = [[UIStackView alloc] initWithArrangedSubviews:@[
        heading, [self label:@"Cursor style"], _styles, [self label:@"Cursor size"], _size,
        [self label:@"Cursor color"], _colorWell, shadowRow
    ]];
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 11;
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    [_panel addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:_panel.leadingAnchor constant:15],
        [stack.trailingAnchor constraintEqualToAnchor:_panel.trailingAnchor constant:-15],
        [stack.topAnchor constraintEqualToAnchor:_panel.topAnchor constant:15],
        [stack.bottomAnchor constraintEqualToAnchor:_panel.bottomAnchor constant:-15]
    ]];

    _bubble = [UIButton buttonWithType:UIButtonTypeSystem];
    _bubble.backgroundColor = [UIColor colorWithRed:0.12 green:0.45 blue:0.96 alpha:0.97];
    _bubble.layer.cornerRadius = 25;
    _bubble.layer.borderWidth = 1;
    _bubble.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.42].CGColor;
    [_bubble setTitle:@"↖" forState:UIControlStateNormal];
    [_bubble setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    _bubble.titleLabel.font = [UIFont systemFontOfSize:25 weight:UIFontWeightBold];
    [_bubble addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:_bubble];
    [_bubble addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragBubble:)]];
    [self syncControls];
    [self layoutControls];
}
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutControls];
}
- (void)layoutControls {
    if (!_bubble || !_panel) return;
    if (CGPointEqualToPoint(_bubbleCenter, CGPointZero))
        _bubbleCenter = CGPointMake(CGRectGetWidth(self.view.bounds)-42, CGRectGetHeight(self.view.bounds)-62);
    _bubble.bounds = CGRectMake(0, 0, 50, 50);
    _bubble.center = _bubbleCenter;
    _panel.frame = CGRectMake(MAX(12, CGRectGetWidth(self.view.bounds)-304),
                              MAX(12, CGRectGetHeight(self.view.bounds)-374), 288, 286);
}
- (void)syncControls {
    ICursorRuntime *r = ICursorRuntime.shared;
    _styles.selectedSegmentIndex = [@[@"macOS", @"Windows", @"Classic"] indexOfObject:r.styleName];
    _size.value = r.cursorSize;
    _colorWell.selectedColor = r.cursorColor;
    _shadow.on = r.shadowEnabled;
}
- (void)togglePanel {
    _panel.hidden = !_panel.hidden;
    [_bubble setTitle:_panel.hidden ? @"↖" : @"×" forState:UIControlStateNormal];
    if (!_panel.hidden) [self syncControls];
}
- (void)styleChanged:(UISegmentedControl *)s {
    [NSUserDefaults.standardUserDefaults setInteger:s.selectedSegmentIndex forKey:kStyleKey];
    [ICursorRuntime.shared refresh];
}
- (void)sizeChanged:(UISlider *)s { [NSUserDefaults.standardUserDefaults setDouble:s.value forKey:kSizeKey]; [ICursorRuntime.shared refresh]; }
- (void)colorChanged:(UIColorWell *)well {
    UIColor *color = well.selectedColor ?: UIColor.systemBlueColor;
    CGFloat red = 0, green = 0, blue = 0, alpha = 1;
    if (![color getRed:&red green:&green blue:&blue alpha:&alpha]) {
        CGFloat white = 0;
        [color getWhite:&white alpha:&alpha];
        red = green = blue = white;
    }
    [NSUserDefaults.standardUserDefaults setObject:@[@(red), @(green), @(blue), @(alpha)] forKey:kColorKey];
    [ICursorRuntime.shared refresh];
}
- (void)shadowChanged:(UISwitch *)s { [NSUserDefaults.standardUserDefaults setBool:s.isOn forKey:kShadowKey]; [ICursorRuntime.shared refresh]; }
- (void)dragBubble:(UIPanGestureRecognizer *)g {
    CGPoint delta = [g translationInView:self.view];
    CGPoint c = _bubble.center;
    c.x = MAX(28, MIN(CGRectGetWidth(self.view.bounds)-28, c.x+delta.x));
    c.y = MAX(28, MIN(CGRectGetHeight(self.view.bounds)-28, c.y+delta.y));
    _bubble.center = c; _bubbleCenter = c;
    [g setTranslation:CGPointZero inView:self.view];
}
@end

static void ICursorConfigurationChanged(CFNotificationCenterRef center, void *observer,
                                         CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    dispatch_async(dispatch_get_main_queue(), ^{ [ICursorRuntime.shared refresh]; });
}

%hook UIWindow
- (void)makeKeyAndVisible {
    %orig;
    dispatch_async(dispatch_get_main_queue(), ^{ [ICursorRuntime.shared installInWindow:self]; });
}
%end

static void ICursorInstallInAllScenes(void) {
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if (![scene isKindOfClass:UIWindowScene.class]) continue;
        for (UIWindow *window in ((UIWindowScene *)scene).windows)
            [ICursorRuntime.shared installInWindow:window];
    }
}

%ctor {
    @autoreleasepool {
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
            ICursorConfigurationChanged, ICursorConfigDidChangeNotification, NULL,
            CFNotificationSuspensionBehaviorCoalesce);
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
            object:nil queue:NSOperationQueue.mainQueue usingBlock:^(__unused NSNotification *note) {
                ICursorInstallInAllScenes();
            }];
        dispatch_async(dispatch_get_main_queue(), ^{
            ICursorInstallInAllScenes();
            NSLog(@"[iCursorTweak] Loaded in %@ (%@); app-local cursor UI ready.",
                  NSProcessInfo.processInfo.processName ?: @"unknown",
                  NSBundle.mainBundle.bundleIdentifier ?: @"unknown.bundle");
        });
    }
}

%dtor {
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL,
        ICursorConfigDidChangeNotification, NULL);
}
