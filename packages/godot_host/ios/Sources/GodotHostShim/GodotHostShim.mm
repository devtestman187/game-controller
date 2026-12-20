// NOT COMPILED: written on a PC with no Swift or Xcode. Every class and selector name below comes from a read of the
// engine source (4.8-stable) and was never checked against a real build.
//
// Glue between the app and the Godot engine library. The engine ships no headers, so the three classes we use are
// declared here by hand.
#import "GodotHostShim.h"

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/message.h>

@interface GDTView : UIView
- (void)startRendering;
- (void)stopRendering;
@end

@interface GDTViewController : UIViewController
@property(nonatomic, readonly) GDTView *godotView;
@end

@interface GDTAppDelegateService : NSObject
// The engine keeps this one weak, so the shim holds the controller strongly (see sController).
@property(class, nonatomic, weak) GDTViewController *viewController;
@end

// C++ linkage on purpose (the engine's symbol is mangled): NOT inside extern "C".
extern int apple_embedded_main(int, char **);

// The two functions the engine library expects from the app. C++ linkage, empty bodies.
void godot_apple_embedded_plugins_initialize() {}
void godot_apple_embedded_plugins_deinitialize() {}

static GDTViewController *sController = nil;  // strong: the engine's own reference is weak
static GDTAppDelegateService *sService = nil;  // created on the first scene event
static bool sStartCalled = false;
static bool sEngineMainOk = false;  // apple_embedded_main returned 0: never call it again
static int sStartResult = 0;
static bool sStarted = false;
static bool sRateSaved = false;
static NSInteger sOwnRate = 0;

static UIView *GodotContainerView(void) {
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:[UIWindowScene class]]) continue;
    if (scene.activationState != UISceneActivationStateForegroundActive) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      if (window.isKeyWindow && window.rootViewController != nil) return window.rootViewController.view;
    }
  }
  return nil;
}

int godot_shim_start(int argc, char *const *argv) {
  if (![NSThread isMainThread]) return -4;
  if (sStarted) return 0;
  if (sStartCalled && !sEngineMainOk) return sStartResult;

  if (!sEngineMainOk) {
    sStartCalled = true;

    // Referenced directly (not through NSClassFromString) so the linker pulls these objects from the archive.
    GDTViewController *created = [[GDTViewController alloc] init];
    if (created == nil) {
      sStartResult = -1;
      return sStartResult;
    }
    sController = created;
    GDTAppDelegateService.viewController = created;

    // The engine copies argv; the caller keeps it alive anyway. Never logged.
    int result = apple_embedded_main(argc, const_cast<char **>(argv));
    if (result != 0) {
      sStartResult = result;  // kept; the app is never exited from here
      return sStartResult;
    }
    sEngineMainOk = true;
  }

  // Attach step: a later call retries only this part when no window was ready yet (-2). The engine is never started
  // twice.
  UIView *container = GodotContainerView();
  if (container == nil) {
    sStartResult = -2;
    return sStartResult;
  }
  GDTViewController *controller = sController;
  UIView *view = controller.view;
  view.frame = container.bounds;
  view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  [container addSubview:view];
  [container bringSubviewToFront:view];
  // Never addChildViewController, never present, never viewDidAppear: the view is only a subview.
  [controller.godotView startRendering];

  sStarted = true;
  sStartResult = 0;
  return 0;
}

bool godot_shim_started(void) {
  if (![NSThread isMainThread]) return false;
  return sStarted;
}

void godot_shim_show(void) {
  if (![NSThread isMainThread] || !sStarted) return;
  UIView *view = sController.view;
  view.hidden = NO;
  [view.superview bringSubviewToFront:view];
}

void godot_shim_hide(void) {
  if (![NSThread isMainThread] || !sStarted) return;
  sController.view.hidden = YES;  // stays in the tree; never removed
}

void godot_shim_set_frame_rate(int fps) {
  if (![NSThread isMainThread] || !sStarted) return;
  GDTView *view = sController.godotView;
  SEL setter = @selector(setPreferredFrameRate:);
  if (![view respondsToSelector:setter]) return;
  if (!sRateSaved) {
    SEL getter = @selector(preferredFrameRate);
    if ([view respondsToSelector:getter]) {
      sOwnRate = ((NSInteger(*)(id, SEL))objc_msgSend)(view, getter);
      sRateSaved = true;
    }
  }
  NSInteger rate = fps;
  if (fps == 0) {
    if (!sRateSaved) return;  // no way to know the view's own rate: leave it alone
    rate = sOwnRate;
  }
  [view stopRendering];
  ((void (*)(id, SEL, NSInteger))objc_msgSend)(view, setter, rate);
  [view startRendering];
}

bool godot_shim_scene_event(int kind) {
  if (![NSThread isMainThread] || !sStarted) return false;
  SEL selector;
  switch (kind) {
    case 0: selector = @selector(sceneDidBecomeActive:); break;
    case 1: selector = @selector(sceneWillResignActive:); break;
    case 2: selector = @selector(sceneWillEnterForeground:); break;
    case 3: selector = @selector(sceneDidEnterBackground:); break;
    default: return false;
  }
  if (sService == nil) sService = [[GDTAppDelegateService alloc] init];
  if (![sService respondsToSelector:selector]) return false;
  // A typed call through the method's implementation: no performSelector warning, no ARC leak guess.
  IMP imp = [sService methodForSelector:selector];
  ((void (*)(id, SEL, id))imp)(sService, selector, nil);
  return true;
}
