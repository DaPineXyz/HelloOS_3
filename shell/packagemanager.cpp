#include "packagemanager.h"
#include <QDebug>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QJsonDocument>
#include <QJsonObject>
#include <QRegularExpression>
#include <QUrl>
#include <algorithm>

PackageManager::PackageManager(QObject *parent) : QObject(parent) {}

static QString cstr(const QByteArray &b)
{
    int n = b.indexOf('\0');
    return QString::fromUtf8(n < 0 ? b : b.left(n));
}

bool PackageManager::extractTar(const QString &file, const QString &dest, QString *err) const
{
    QFile f(file);
    if (!f.open(QIODevice::ReadOnly)) { *err = "can't open " + file; return false; }
    QDir().mkpath(dest);
    QString longName;

    for (;;) {
        const QByteArray h = f.read(512);
        if (h.isEmpty()) break;
        if (h.size() < 512) { *err = "archive is truncated"; return false; }
        if (h.count('\0') == 512) break;                       // end-of-archive block

        bool ok = false;
        const qint64 size = cstr(h.mid(124, 12)).trimmed().toLongLong(&ok, 8);
        if (!ok || size < 0 || size > 64 * 1024 * 1024) { *err = "bad entry size"; return false; }
        const qint64 padded = (size + 511) / 512 * 512;
        const char type = h[156];

        QString name = cstr(h.left(100));
        if (h.mid(257, 5) == "ustar") {
            const QString prefix = cstr(h.mid(345, 155));
            if (!prefix.isEmpty()) name = prefix + "/" + name;
        }
        if (!longName.isEmpty()) { name = longName; longName.clear(); }

        QByteArray data = f.read(padded);
        if (data.size() < padded) { *err = "archive is truncated"; return false; }
        data.truncate(size);

        if (type == 'L') { longName = cstr(data); continue; } // GNU long name
        if (type == 'x' || type == 'g') continue;            // pax headers: ignore

        while (name.startsWith("./")) name = name.mid(2);
        while (name.endsWith('/')) name.chop(1);
        if (name.isEmpty() || name == ".") continue;
        if (name.startsWith('/') || name.split('/').contains("..")) {
            *err = "unsafe path in archive: " + name; return false;
        }
        const QString out = dest + "/" + name;

        if (type == '5') { QDir().mkpath(out); continue; }
        if (type != '0' && type != '\0' && type != '7') continue; // links, devices: ignored

        QDir().mkpath(QFileInfo(out).absolutePath());
        QFile o(out);
        if (!o.open(QIODevice::WriteOnly) || o.write(data) != data.size()) {
            *err = "can't write " + out; return false;
        }
    }
    return true;
}

bool PackageManager::loadOne(const QString &file, const QString &pkgDir)
{
    const QString base = QFileInfo(file).completeBaseName();
    const QString key = "pkg:" + base;
    const QString title = "Package error";
    const QString stage = m_runtime + "/staging/" + base;
    QString err;

    if (!extractTar(pkgDir + "/" + file, stage, &err)) {
        reportError(key, title, file + " could not be unpacked:\n" + err);
        QDir(stage).removeRecursively();
        return false;
    }

    QFile mf(stage + "/manifest.json");
    if (!mf.open(QIODevice::ReadOnly)) {
        reportError(key, title, file + " has no manifest.json.");
        QDir(stage).removeRecursively();
        return false;
    }
    QJsonParseError pe;
    const QJsonObject m = QJsonDocument::fromJson(mf.readAll(), &pe).object();
    if (pe.error != QJsonParseError::NoError) {
        reportError(key, title, file + ": manifest.json is invalid:\n" + pe.errorString());
        QDir(stage).removeRecursively();
        return false;
    }

    Pkg p;
    p.id = m["id"].toString();
    p.name = m["name"].toString();
    p.version = m["version"].toString();
    p.type = m["type"].toString();
    p.entry = m["entry"].toString();
    p.icon = m["icon"].toString();
    p.order = m["order"].toInt(100);
    const QString module = m["module"].toString();

    static const QRegularExpression idRx("^[a-z][a-z0-9_.-]*$");
    QString bad;
    if (!idRx.match(p.id).hasMatch()) bad = "\"id\" is missing or invalid";
    else if (p.name.isEmpty()) bad = "\"name\" is missing";
    else if (p.version.isEmpty()) bad = "\"version\" is missing";
    else if (p.type != "systemui" && p.type != "launcher" && p.type != "app" && p.type != "library"
             && p.type != "incallui")
        bad = "\"type\" must be systemui, launcher, app, library or incallui";
    else if (p.type == "library" && module.isEmpty()) bad = "a library needs a \"module\"";
    else if (p.type != "library" && p.entry.isEmpty()) bad = "\"entry\" is missing";
    else if (m_pkgs.contains(p.id)) bad = "id \"" + p.id + "\" is already installed";
    if (!bad.isEmpty()) {
        reportError(key, title, file + ": " + bad + ".");
        QDir(stage).removeRecursively();
        return false;
    }

    // Libraries are unpacked where QML's import path finds them (HelloOS.UI -> imports/HelloOS/UI)
    p.dir = (p.type == "library")
        ? m_runtime + "/imports/" + QString(module).replace('.', '/')
        : m_runtime + "/pkgs/" + p.id;
    QDir().mkpath(QFileInfo(p.dir).absolutePath());
    if (!QDir().rename(stage, p.dir)) {
        reportError(key, title, file + ": can't install into " + p.dir);
        QDir(stage).removeRecursively();
        return false;
    }
    m_pkgs.insert(p.id, p);
    qInfo().noquote() << "package" << p.id << p.version << "(" << p.type << ")";
    return true;
}

bool PackageManager::loadAll(const QString &pkgDir, const QString &runtimeDir)
{
    m_runtime = runtimeDir;
    QDir(m_runtime).removeRecursively();
    QDir().mkpath(m_runtime);

    const QStringList files = QDir(pkgDir).entryList(QStringList() << "*.pkg", QDir::Files, QDir::Name);
    if (files.isEmpty()) {
        reportError("pkgdir", "No packages found", "There are no .pkg files in " + pkgDir + ".");
        return false;
    }
    for (const QString &f : files) loadOne(f, pkgDir);
    QDir(m_runtime + "/staging").removeRecursively();

    QList<Pkg> apps;
    for (const Pkg &p : m_pkgs) if (p.type == "app") apps << p;
    std::sort(apps.begin(), apps.end(), [](const Pkg &a, const Pkg &b) {
        return a.order != b.order ? a.order < b.order : a.name < b.name; });
    for (const Pkg &p : apps) m_apps << info(p.id);

    return has("systemui");
}

QString PackageManager::entryPath(const QString &id) const
{
    if (!m_pkgs.contains(id)) return QString();
    const Pkg &p = m_pkgs[id];
    const QString path = p.dir + "/" + p.entry;
    return QFileInfo::exists(path) ? path : QString();
}

QString PackageManager::assetPath(const QString &id, const QString &rel) const
{
    if (!m_pkgs.contains(id) || rel.isEmpty() || rel.contains("..")) return QString();
    return m_pkgs[id].dir + "/" + rel;
}

QVariantMap PackageManager::info(const QString &id) const
{
    QVariantMap v;
    if (!m_pkgs.contains(id)) return v;
    const Pkg &p = m_pkgs[id];
    v["id"] = p.id; v["name"] = p.name; v["version"] = p.version;
    v["type"] = p.type; v["entry"] = p.entry; v["icon"] = p.icon; v["order"] = p.order;
    v["iconUrl"] = assetUrl(id, p.icon);   // "" when the manifest declares no icon
    return v;
}

QString PackageManager::entryUrl(const QString &id) const
{
    const QString p = entryPath(id);
    return p.isEmpty() ? QString() : QUrl::fromLocalFile(p).toString();
}

QString PackageManager::assetUrl(const QString &id, const QString &rel) const
{
    const QString p = assetPath(id, rel);
    return p.isEmpty() ? QString() : QUrl::fromLocalFile(p).toString();   // may not exist: QML reports that
}

void PackageManager::reportError(const QString &key, const QString &title, const QString &message)
{
    qWarning().noquote() << "[error]" << title << "-" << message;
    if (m_uiReady) {
        emit errorRaised(key, title, message);
    } else {
        QVariantMap e; e["key"] = key; e["title"] = title; e["message"] = message;
        m_pending << e;
    }
}

QVariantList PackageManager::takePendingErrors()
{
    m_uiReady = true;
    const QVariantList out = m_pending;
    m_pending.clear();
    return out;
}

bool PackageManager::fileExists(const QString &url) const
{
    const QUrl u(url);
    return QFileInfo(u.isLocalFile() ? u.toLocalFile() : url).isFile();
}

QString PackageManager::snapshotPath(const QString &id)
{
    static int counter = 0;
    QString safe = id;
    safe.replace(QRegularExpression("[^A-Za-z0-9_.-]"), "_");
    const QString dir = m_runtime + "/snaps";
    QDir().mkpath(dir);
    const QStringList old = QDir(dir).entryList(QStringList() << safe + "-*.png", QDir::Files);
    for (const QString &f : old) QFile::remove(dir + "/" + f);
    return dir + "/" + safe + "-" + QString::number(++counter) + ".png";
}
