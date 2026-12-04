#pragma once
#include <QObject>
#include <QHash>
#include <QString>
#include <QVariantList>
#include <QVariantMap>

// Finds every *.pkg, unpacks it into a runtime directory, reads its manifest.json
// and tells QML where things are. A .pkg is a plain (ustar) tar archive.
//
//   manifest.json: { "id", "name", "version", "type", "entry", "icon", "order", "module" }
//   type = systemui | launcher | app | library   ("library" needs "module", e.g. HelloOS.UI)
class PackageManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList apps READ apps CONSTANT)   // type "app" packages, sorted
public:
    explicit PackageManager(QObject *parent = nullptr);

    bool loadAll(const QString &pkgDir, const QString &runtimeDir);
    QString importPath() const { return m_runtime + "/imports"; }
    QString entryPath(const QString &id) const;
    QString assetPath(const QString &id, const QString &rel) const;
    bool has(const QString &id) const { return m_pkgs.contains(id); }
    QVariantList apps() const { return m_apps; }

    Q_INVOKABLE QVariantMap info(const QString &id) const;           // {} if not installed
    Q_INVOKABLE QString entryUrl(const QString &id) const;           // "" if missing
    // A fresh file path for a recents snapshot of app `id` (older snapshots of that app are deleted).
    Q_INVOKABLE QString snapshotPath(const QString &id);
    Q_INVOKABLE bool fileExists(const QString &url) const;  // file:// URL or path
    Q_INVOKABLE QString assetUrl(const QString &id, const QString &rel) const; // "" if rel is empty
    // key dedupes (same key = shown once); pass "" to always show the dialog
    Q_INVOKABLE void reportError(const QString &key, const QString &title, const QString &message);
    // Called once by SystemUI when it is ready; returns errors raised before that.
    Q_INVOKABLE QVariantList takePendingErrors();

signals:
    void errorRaised(const QString &key, const QString &title, const QString &message);

private:
    struct Pkg { QString id, name, version, type, entry, icon, dir; int order = 100; };
    bool extractTar(const QString &file, const QString &dest, QString *err) const;
    bool loadOne(const QString &file, const QString &pkgDir);

    QString m_runtime;
    QHash<QString, Pkg> m_pkgs;
    QVariantList m_apps;
    QVariantList m_pending;
    bool m_uiReady = false;
};
