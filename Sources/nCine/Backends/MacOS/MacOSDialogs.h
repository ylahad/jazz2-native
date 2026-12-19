#pragma once

#include <CommonBase.h>

#if defined(DEATH_TARGET_APPLE) && !defined(DEATH_TARGET_IOS)

#include <Containers/String.h>
#include <Containers/StringView.h>

namespace nCine::Backends
{
	/** @brief Native macOS dialogs and application helpers, implemented in Objective-C++ */
	class MacOSDialogs
	{
	public:
		MacOSDialogs() = delete;

		/**
			@brief Shows the system folder picker and returns the selected path, or an empty string if cancelled

			Leaves fullscreen first if needed, because the panel can't be shown above a fullscreen game window.
		*/
		static Death::Containers::String PickFolder(Death::Containers::StringView title, Death::Containers::StringView prompt);

		/** @brief Starts a new instance of this application bundle, the caller should quit afterwards */
		static bool RelaunchApplication();
	};
}

#endif
