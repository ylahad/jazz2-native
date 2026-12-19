#pragma once

#include "../../Main.h"

#include <Containers/String.h>
#include <Containers/StringView.h>

using namespace Death::Containers;
using namespace Death::Containers::Literals;

namespace Jazz2::Utils
{
	/**
		@brief Copies the files of an original *Jazz Jackrabbit 2* installation into the `Source` directory

		Used by the native import on desktop platforms that have no file manager integration of their own, so the player
		doesn't have to find the hidden `Source` directory by hand. Only files the player already has are copied, nothing
		is downloaded or generated. The conversion itself is done by the usual cache refresh on the next start.
	*/
	class GameDataImporter
	{
	public:
		/** @brief Outcome of @ref Import() */
		enum class Status {
			Success,				/**< Files were copied */
			NotFound,				/**< The selected directory doesn't contain `Anims.j2a` or `AnimsSw.j2a` */
			SameDirectory,			/**< The selected directory is the `Source` directory itself, or inside it */
			CopyFailed				/**< At least one file couldn't be copied */
		};

		/** @brief Result of @ref Import() */
		struct Result {
			Status Code;
			std::int32_t FilesCopied;
			std::int32_t LevelsFound;
			std::int32_t EpisodesFound;
			bool IsSharewareDemo;
			/** @brief First file that couldn't be copied, if @ref Status::CopyFailed */
			String FailedFile;
		};

		GameDataImporter() = delete;

		/**
			@brief Returns the directory with the original game files inside @p selectedPath, or an empty string

			The files are expected at the top level, which is how the original installer, GOG and Steam lay them out.
			A single nested directory is also searched, so a parent directory (or a mounted disc) can be selected.
		*/
		static String FindGameRoot(StringView selectedPath);

		/** @brief Copies the game files found in @p selectedPath into @p sourcePath, keeping relative paths */
		static Result Import(StringView selectedPath, StringView sourcePath);

		/** @brief Returns `true` if a file with this extension (lower-case, without dot) is never copied */
		static bool IsSkippedExtension(StringView extension);

	private:
		static bool ContainsAnims(StringView path, bool& isShareware);
		static bool IsInside(StringView path, StringView parent);
		static bool CopyTree(StringView from, StringView to, Result& result);
	};
}
