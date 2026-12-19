#include "GameDataImporter.h"

#include <IO/FileSystem.h>

using namespace Death::IO;

namespace Jazz2::Utils
{
	String GameDataImporter::FindGameRoot(StringView selectedPath)
	{
		if (selectedPath.empty() || !fs::DirectoryExists(selectedPath)) {
			return {};
		}

		bool isShareware;
		if (ContainsAnims(selectedPath, isShareware)) {
			return selectedPath;
		}

		// One level down only, so a parent directory or a mounted disc can be picked, but a whole disk isn't scanned
		for (auto item : fs::Directory(selectedPath, fs::EnumerationOptions::SkipFiles | fs::EnumerationOptions::SkipSpecial)) {
			String child = item;
			if (ContainsAnims(child, isShareware)) {
				return child;
			}
		}

		return {};
	}

	GameDataImporter::Result GameDataImporter::Import(StringView selectedPath, StringView sourcePath)
	{
		Result result{};

		String gameRoot = FindGameRoot(selectedPath);
		if (gameRoot.empty()) {
			result.Code = Status::NotFound;
			return result;
		}

		// Copying the directory into itself would never finish, and copying from inside it is pointless
		if (IsInside(gameRoot, sourcePath) || IsInside(sourcePath, gameRoot)) {
			result.Code = Status::SameDirectory;
			return result;
		}

		ContainsAnims(gameRoot, result.IsSharewareDemo);

		if (!fs::CreateDirectories(sourcePath) || !CopyTree(gameRoot, sourcePath, result)) {
			result.Code = Status::CopyFailed;
			return result;
		}

		result.Code = Status::Success;
		return result;
	}

	bool GameDataImporter::IsSkippedExtension(StringView extension)
	{
		// Programs and their settings of the original release are useless here, and the macOS quarantine flag on them
		// only causes confusion. Everything else is copied as is, the conversion decides what it needs.
		return (extension == "exe"_s || extension == "dll"_s || extension == "com"_s || extension == "bat"_s ||
				extension == "pif"_s || extension == "lnk"_s || extension == "ini"_s);
	}

	bool GameDataImporter::ContainsAnims(StringView path, bool& isShareware)
	{
		isShareware = false;
		if (!fs::FindPathCaseInsensitive(fs::CombinePath(path, "Anims.j2a"_s)).empty()) {
			return true;
		}
		if (!fs::FindPathCaseInsensitive(fs::CombinePath(path, "AnimsSw.j2a"_s)).empty()) {
			isShareware = true;
			return true;
		}
		return false;
	}

	bool GameDataImporter::IsInside(StringView path, StringView parent)
	{
		String absolutePath = fs::GetAbsolutePath(path);
		String absoluteParent = fs::GetAbsolutePath(parent);
		if (absolutePath.empty() || absoluteParent.empty()) {
			// A directory that doesn't exist yet can't contain anything
			return false;
		}

		StringView separator = fs::PathSeparator;
		if (!absolutePath.hasSuffix(separator)) {
			absolutePath += separator;
		}
		if (!absoluteParent.hasSuffix(separator)) {
			absoluteParent += separator;
		}
		return absolutePath.hasPrefix(absoluteParent);
	}

	bool GameDataImporter::CopyTree(StringView from, StringView to, Result& result)
	{
		for (auto item : fs::Directory(from, fs::EnumerationOptions::SkipSpecial)) {
			// The view points into the enumerator's buffer, keep a copy before recursing
			String itemPath = item;
			StringView fileName = fs::GetFileName(itemPath);
			if (fileName.empty() || fileName.hasPrefix('.')) {
				// Hidden files, ".DS_Store" and AppleDouble "._*" files from FAT or network volumes
				continue;
			}

			String targetPath = fs::CombinePath(to, fileName);
			if (fs::DirectoryExists(itemPath)) {
				if (!fs::CreateDirectories(targetPath) || !CopyTree(itemPath, targetPath, result)) {
					return false;
				}
				continue;
			}

			String extension = fs::GetExtension(fileName);
			if (IsSkippedExtension(extension)) {
				continue;
			}

			if (!fs::Copy(itemPath, targetPath, true)) {
				result.FailedFile = fileName;
				return false;
			}

			result.FilesCopied++;
			if (extension == "j2l"_s) {
				result.LevelsFound++;
			} else if (extension == "j2e"_s) {
				result.EpisodesFound++;
			}
		}
		return true;
	}
}
