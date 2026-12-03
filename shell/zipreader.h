#pragma once
#include <QString>

// Minimal .zip extractor (stored + deflate, no zip64, no encryption). Used for boot_anim.zip.
// Entries with unsafe paths ("..", absolute) are rejected; sizes and CRCs are checked.
namespace ZipReader {
bool extractAll(const QString &zipFile, const QString &destDir, QString *err);
}
