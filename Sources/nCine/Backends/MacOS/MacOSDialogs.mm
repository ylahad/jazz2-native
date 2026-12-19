#include "MacOSDialogs.h"

#if defined(DEATH_TARGET_APPLE) && !defined(DEATH_TARGET_IOS)

#import <AppKit/AppKit.h>

// Compiled with ARC (see "ncine_extra_sources.cmake"), so no object here is released by hand
#if !__has_feature(objc_arc)
#	error "MacOSDialogs.mm has to be compiled with -fobjc-arc"
#endif

using namespace Death::Containers;

namespace nCine::Backends
{
	static NSString* ToNSString(StringView value)
	{
		return [[NSString alloc] initWithBytes:value.data() length:value.size() encoding:NSUTF8StringEncoding];
	}

	String MacOSDialogs::PickFolder(StringView title, StringView prompt)
	{
		@autoreleasepool {
			NSOpenPanel* panel = [NSOpenPanel openPanel];
			[panel setCanChooseFiles:NO];
			[panel setCanChooseDirectories:YES];
			[panel setAllowsMultipleSelection:NO];
			[panel setCanCreateDirectories:NO];
			[panel setMessage:ToNSString(title)];
			[panel setPrompt:ToNSString(prompt)];

			// Start in the home directory, GOG and Steam installations and mounted discs are one click away from there
			[panel setDirectoryURL:[NSURL fileURLWithPath:NSHomeDirectory() isDirectory:YES]];

			// A fullscreen SDL or GLFW window sits in its own Space, the panel would open behind it
			NSWindow* keyWindow = [NSApp keyWindow];
			bool wasFullscreen = (keyWindow != nil && ([keyWindow styleMask] & NSWindowStyleMaskFullScreen) != 0);
			if (wasFullscreen) {
				[keyWindow toggleFullScreen:nil];
			}

			[NSApp activateIgnoringOtherApps:YES];
			NSModalResponse response = [panel runModal];

			if (wasFullscreen) {
				[keyWindow toggleFullScreen:nil];
			}
			[keyWindow makeKeyAndOrderFront:nil];

			if (response != NSModalResponseOK || [[panel URLs] count] == 0) {
				return {};
			}

			const char* path = [[[[panel URLs] objectAtIndex:0] path] fileSystemRepresentation];
			return (path != nullptr ? String{path} : String{});
		}
	}

	bool MacOSDialogs::RelaunchApplication()
	{
		@autoreleasepool {
			NSURL* bundleUrl = [[NSBundle mainBundle] bundleURL];
			if (bundleUrl == nil || ![[bundleUrl pathExtension] isEqualToString:@"app"]) {
				// Not started from a bundle (e.g. from the build directory), nothing sensible to relaunch
				return false;
			}

			// A second instance is started while this one is still quitting, it waits for nothing from this one
			NSWorkspaceOpenConfiguration* configuration = [NSWorkspaceOpenConfiguration configuration];
			[configuration setCreatesNewApplicationInstance:YES];
			[[NSWorkspace sharedWorkspace] openApplicationAtURL:bundleUrl configuration:configuration completionHandler:nil];
			return true;
		}
	}
}

#endif
