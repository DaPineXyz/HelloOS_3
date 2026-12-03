#include "bootanimation.h"
#include "packagemanager.h"
#include "zipreader.h"
#include <QCollator>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QUrl>
#include <QXmlStreamReader>
#include <algorithm>

BootAnimation::BootAnimation(PackageManager *pkgs, const QString &pkgDir, const QString &runtime, QObject *parent)
    : QObject(parent), m_pkgDir(pkgDir), m_runtime(runtime), m_pkgs(pkgs) {}

QString BootAnimation::findZip() const
{
    QStringList cands;
    if (qEnvironmentVariableIsSet("HELLOOS_BOOTANIM")) cands << qEnvironmentVariable("HELLOOS_BOOTANIM");
    cands << m_pkgDir + "/../boot_anim.zip" << m_pkgDir + "/boot_anim.zip";
    for (const QString &c : cands)
        if (QFileInfo(c).isFile()) return QFileInfo(c).absoluteFilePath();
    return QString();
}

// Resolves a sound file name given in info.xml: zip root first, then inside the part folder.
static QString soundUrl(const QString &root, const QString &partDir, const QString &file)
{
    if (file.isEmpty() || file.contains("..") || file.startsWith('/')) return QString();
    for (const QString &p : { root + "/" + file, root + "/" + partDir + "/" + file })
        if (QFileInfo(p).isFile()) return QUrl::fromLocalFile(p).toString();
    return QString();
}

QVariantMap BootAnimation::load()
{
    QVariantMap res; res["ok"] = false;
    const QString zip = findZip();
    if (zip.isEmpty()) return res;               // not an error: the logo fallback is drawn

    const QString root = m_runtime + "/bootanim";
    const QString title = "Boot animation";
    auto fail = [&](const QString &why) {
        m_pkgs->reportError("bootanim", title, QFileInfo(zip).fileName() + ": " + why + "\nShowing the fallback logo instead.");
        return res;
    };

    QDir(root).removeRecursively();
    QString err;
    if (!ZipReader::extractAll(zip, root, &err)) return fail(err);

    QFile xf(root + "/info.xml");
    if (!xf.open(QIODevice::ReadOnly)) return fail("info.xml is missing");

    int width = 0, height = 0, fps = 30;
    QString background = "#000000", startSound;
    QVariantList parts;
    QString curDir; int curCount = 1, curPause = 0; QString curSound;
    bool inPart = false, sawRoot = false;
    QStringList warnings;

    QXmlStreamReader xml(&xf);
    while (!xml.atEnd()) {
        xml.readNext();
        if (xml.isStartElement()) {
            const QString el = xml.name().toString();
            const QXmlStreamAttributes a = xml.attributes();
            if (el == "bootanimation") {
                sawRoot = true;
                width = a.value("width").toInt(); height = a.value("height").toInt();
                fps = a.hasAttribute("fps") ? a.value("fps").toInt() : 30;
                if (a.hasAttribute("background")) background = a.value("background").toString();
            } else if (el == "part") {
                inPart = true;
                curDir = a.value("dir").toString();
                curCount = a.hasAttribute("count") ? a.value("count").toInt() : 1;
                curPause = a.value("pause").toInt();
                curSound.clear();
            } else if (el == "s") {                       // the sound command: plays once
                QString file = a.value("file").toString();
                if (file.isEmpty()) file = xml.readElementText().trimmed();
                if (inPart) curSound = file; else startSound = file;
            }
        } else if (xml.isEndElement() && xml.name() == "part" && inPart) {
            inPart = false;
            QDir pd(root + "/" + curDir);
            if (curDir.isEmpty() || curDir.contains("..") || curDir.startsWith('/') || !pd.exists()) {
                warnings << "part folder \"" + curDir + "\" not found"; continue;
            }
            QStringList files = pd.entryList(QStringList() << "*.png", QDir::Files);
            QCollator col; col.setNumericMode(true);
            std::sort(files.begin(), files.end(), [&](const QString &x, const QString &y) { return col.compare(x, y) < 0; });
            if (files.isEmpty()) { warnings << "part \"" + curDir + "\" has no PNG frames"; continue; }
            QVariantList frames;
            for (const QString &f : files) frames << QUrl::fromLocalFile(pd.filePath(f)).toString();
            QVariantMap p;
            p["dir"] = curDir; p["count"] = std::max(0, curCount); p["pause"] = std::max(0, curPause);
            p["frames"] = frames;
            p["sound"] = soundUrl(root, curDir, curSound);
            if (!curSound.isEmpty() && p["sound"].toString().isEmpty())
                warnings << "sound file \"" + curSound + "\" not found";
            parts << p;
        }
    }
    if (xml.hasError()) return fail("info.xml is invalid: " + xml.errorString());
    if (!sawRoot) return fail("info.xml has no <bootanimation> element");
    if (width <= 0 || height <= 0) return fail("info.xml needs width and height");
    if (parts.isEmpty()) return fail("info.xml defines no playable <part>");
    if (fps < 1 || fps > 120) fps = 30;
    if (!warnings.isEmpty())
        m_pkgs->reportError("bootanim:warn", title, QFileInfo(zip).fileName() + ":\n" + warnings.join("\n"));

    res["ok"] = true; res["source"] = zip;
    res["width"] = width; res["height"] = height; res["fps"] = fps; res["background"] = background;
    res["sound"] = soundUrl(root, QString(), startSound);
    res["parts"] = parts;
    return res;
}
