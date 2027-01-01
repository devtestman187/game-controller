// NOT COMPILED: written on a PC with no Swift or Xcode. Every class and selector name below comes from a read of the
// engine source (4.8-stable) and was never checked against a real build.
//
// Glue between the app and the Godot engine library. The engine ships no headers, so the three classes we use are
// declared here by hand.
#import "GodotHostShim.h"

#import <AVFAudio/AVFAudio.h>
#import <Foundation/Foundation.h>
#import <MetalFX/MetalFX.h>
#import <UIKit/UIKit.h>

#import <execinfo.h>
#import <mach/mach.h>
#import <objc/runtime.h>
#import <os/proc.h>
#import <stdio.h>
#import <stdlib.h>
#import <time.h>
#import <unistd.h>

@interface GDTView : UIView
// A float in the engine (godot_view_apple_embedded.h): never read or write it through an integer-typed call.
@property(nonatomic) float preferredFrameRate;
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
static float sOwnRate = 0;
// The open native.log descriptor, set from Swift before the engine starts. Plain C globals: the exit hook below reads
// them and must not touch Swift or Objective-C objects.
static volatile int sLogFd = -1;
static bool sExitHookRegistered = false;
// What the turn guard did, for the run log: -1 not run yet, 0 the method was not found, 1 it was swapped.
static int sGuardState = -1;
// Never read. It is there so the app refers to a MetalFX class: a linker can leave out a framework nothing refers to,
// and the engine, which looks the class up by name, would then say the device has no MetalFX. Volatile, so the
// compiler has to keep the store.
static Class volatile sMetalFxClass = nil;

static UIWindow *GodotKeyWindow(void) {
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:[UIWindowScene class]]) continue;
    if (scene.activationState != UISceneActivationStateForegroundActive) continue;
    for (UIWindow *window in ((UIWindowScene *)scene).windows) {
      if (window.isKeyWindow && window.rootViewController != nil) return window;
    }
  }
  return nil;
}

static UIView *GodotContainerView(void) {
  return GodotKeyWindow().rootViewController.view;
}

// Puts the engine's view in the key window directly below the app's own view: the engine keeps drawing there, and the
// app's view covers it. False when there is no window yet.
static bool GodotParkView(UIView *view) {
  UIWindow *window = GodotKeyWindow();
  UIView *root = window.rootViewController.view;
  if (window == nil || root == nil) return false;
  view.frame = window.bounds;
  view.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
  view.hidden = NO;
  if (root.superview == window) {
    [window insertSubview:view belowSubview:root];
  } else {
    [window insertSubview:view atIndex:0];
  }
  return true;
}

// The engine's Apple setup patches our root view controller with its own orientation rules. Its default allows only one
// landscape side, so a phone held the other way turns over and stays that way. This empty method replaces that one
// helper before the engine starts, so Flutter's orientation choice is the one that applies.
static void GodotPropagateNothing(id self, SEL _cmd) {}

static void GodotKeepAppPreferences(void) {
  Method method = class_getInstanceMethod([GDTViewController class],
                                          sel_registerName("propagateUIPreferencesToRootViewController"));
  if (method == NULL) {
    sGuardState = 0;
    return;
  }
  method_setImplementation(method, (IMP)GodotPropagateNothing);
  sGuardState = 1;
}

// The game makes its own sound. The engine's own launch step, which this app skips, would set the session up: its kind is
// the engine's default (quiet when the phone is on silent, other apps' music goes on). Before the engine starts, because
// it reads the sample rate then. An error leaves the session as it was: the game runs all the same.
static void GodotWakeSound(void) {
  [[AVAudioSession sharedInstance] setActive:YES error:nil];
}

static void GodotPrepareSound(void) {
  [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryAmbient error:nil];
  GodotWakeSound();
}

// A call or an alarm takes the sound away and gives it back. The engine has the answer to both, but adds its observer
// only in the launch step this app skips.
static void GodotSoundBreak(NSNotification *note) {
  if (sService == nil) sService = [[GDTAppDelegateService alloc] init];
  NSNumber *kind = note.userInfo[AVAudioSessionInterruptionTypeKey];
  if (kind.unsignedIntegerValue == AVAudioSessionInterruptionTypeEnded) GodotWakeSound();
  SEL selector = @selector(onAudioInterruption:);
  if (![sService respondsToSelector:selector]) return;
  IMP imp = [sService methodForSelector:selector];
  ((void (*)(id, SEL, id))imp)(sService, selector, note);
}

static void GodotWatchSoundBreaks(void) {
  [[NSNotificationCenter defaultCenter] addObserverForName:AVAudioSessionInterruptionNotification
                                                    object:nil
                                                     queue:[NSOperationQueue mainQueue]
                                                usingBlock:^(NSNotification *note) {
                                                  GodotSoundBreak(note);
                                                }];
}

int godot_shim_start(int argc, char *const *argv) {
  if (![NSThread isMainThread]) return -4;
  if (sStarted) return 0;
  if (sStartCalled && !sEngineMainOk) return sStartResult;

  if (!sEngineMainOk) {
    sStartCalled = true;

    // Before the engine asks what the device supports. The class is new in iOS 16; the app starts on 15.
    if (@available(iOS 16.0, *)) {
      sMetalFxClass = [MTLFXSpatialScalerDescriptor class];
    }

    // Referenced directly (not through NSClassFromString) so the linker pulls these objects from the archive.
    GodotKeepAppPreferences();
    GDTViewController *created = [[GDTViewController alloc] init];
    if (created == nil) {
      sStartResult = -1;
      return sStartResult;
    }
    sController = created;
    GDTAppDelegateService.viewController = created;
    GodotPrepareSound();

    // The engine copies argv; the caller keeps it alive anyway. Never logged.
    int result = apple_embedded_main(argc, const_cast<char **>(argv));
    if (result != 0) {
      sStartResult = result;  // kept; the app is never exited from here
      return sStartResult;
    }
    sEngineMainOk = true;
    GodotWatchSoundBreaks();  // once: this block runs once
  }

  // Attach step: a later call retries only this part when no window was ready yet (-2). The engine is never started
  // twice.
  GDTViewController *controller = sController;
  UIView *view = controller.view;
  // The first attach parks the view below the app's own view: the engine renders, the player still sees the app.
  if (!GodotParkView(view)) {
    sStartResult = -2;
    return sStartResult;
  }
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

int32_t godot_shim_turn_guard(void) {
  return (int32_t)sGuardState;
}

int32_t godot_shim_screen_side(void) {
  if (![NSThread isMainThread]) return 0;
  // The same scene the container view is put in: the foreground active window scene.
  for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
    if (![scene isKindOfClass:[UIWindowScene class]]) continue;
    if (scene.activationState != UISceneActivationStateForegroundActive) continue;
    return (int32_t)((UIWindowScene *)scene).effectiveGeometry.interfaceOrientation;
  }
  return 0;
}

void godot_shim_park(void) {
  if (![NSThread isMainThread] || !sStarted) return;
  GodotParkView(sController.view);
}

void godot_shim_show(void) {
  if (![NSThread isMainThread] || !sStarted) return;
  UIView *view = sController.view;
  view.hidden = NO;
  UIView *container = GodotContainerView();
  if (container != nil && view.superview != container) {
    // Parked below the app's view, or the window changed (a second iPad window, a scene that reconnected): move the
    // view into the app's view again.
    view.frame = container.bounds;
    [container addSubview:view];
  }
  [view.superview bringSubviewToFront:view];
}

void godot_shim_hide(void) {
  if (![NSThread isMainThread] || !sStarted) return;
  sController.view.hidden = YES;  // stays in the tree; never removed
}

void godot_shim_set_frame_rate(int fps) {
  if (![NSThread isMainThread] || !sStarted) return;
  GDTView *view = sController.godotView;
  // Only the property is set: the engine's own setter restarts its display link when it can render. No stop or start
  // here, so a call from a notification block never replaces the link in the middle of a frame.
  if (!sRateSaved) {
    sOwnRate = view.preferredFrameRate;  // read once, before the first change
    sRateSaved = true;
  }
  view.preferredFrameRate = (fps == 0) ? sOwnRate : (float)fps;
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
  // In front again: the system may have put the session to sleep, and the engine only starts its own sound unit.
  if (kind == 0 || kind == 2) GodotWakeSound();
  // A typed call through the method's implementation: no performSelector warning, no ARC leak guess.
  IMP imp = [sService methodForSelector:selector];
  ((void (*)(id, SEL, id))imp)(sService, selector, nil);
  return true;
}

// Runs when the process ends through exit(): writes one line and the stack to the descriptor that is already open, and
// syncs. Only C calls on stack buffers; no Swift, no Objective-C, no heap use of our own.
static void GodotExitHook(void) {
  int fd = sLogFd;
  if (fd < 0) return;
  char line[64];
  time_t now = time(NULL);
  struct tm parts;
  if (gmtime_r(&now, &parts) != NULL) {
    int length = snprintf(line, sizeof(line), "%04d-%02d-%02dT%02d:%02d:%02dZ exit\n", parts.tm_year + 1900,
                          parts.tm_mon + 1, parts.tm_mday, parts.tm_hour, parts.tm_min, parts.tm_sec);
    if (length > 0 && length < (int)sizeof(line)) {
      ssize_t written = write(fd, line, (size_t)length);
      (void)written;
    }
  }
  void *frames[64];
  int count = backtrace(frames, 64);
  if (count > 0) backtrace_symbols_fd(frames, count, fd);
  fsync(fd);
}

void godot_shim_set_log_fd(int fd) {
  sLogFd = fd;
  if (fd >= 0 && !sExitHookRegistered) {
    sExitHookRegistered = true;
    atexit(GodotExitHook);
  }
}

int godot_shim_footprint_mb(void) {
  task_vm_info_data_t info;
  mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
  kern_return_t result = task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
  if (result != KERN_SUCCESS) return 0;
  return (int)(info.phys_footprint / (1024ULL * 1024ULL));
}

int godot_shim_free_mb(void) {
  return (int)(os_proc_available_memory() / (1024ULL * 1024ULL));
}

void godot_shim_test_fault(int kind) {
  switch (kind) {
    case 0: {
      volatile int *nothing = nullptr;
      *nothing = 1;  // a write through a null pointer
      break;
    }
    case 1:
      exit(3);
      break;
    case 2:
      for (;;) sleep(1000);  // the calling thread never returns
      break;
    default:
      break;
  }
}
