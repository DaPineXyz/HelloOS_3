#pragma once
#include <QObject>
#include <QString>
#include <QVariantMap>

class PackageManager;

// Finds boot_anim.zip, unpacks it into <runtime>/bootanim and reads its info.xml.
//
//   <bootanimation width height fps background>
//     <part dir count pause>        dir = folder of PNG frames, count 0 = loop until boot is done
//       <s file="boot.wav"/>        sound command: plays once when this part starts
//                                   (directly under <bootanimation> = once at the very start)
//
// Search order: $HELLOOS_BOOTANIM, <pkgDir>/../boot_anim.zip (installed: /usr/share/helloos),
// <pkgDir>/boot_anim.zip (dev). Nothing found -> load() returns {ok:false} silently and
// the QML draws logo_fallback.png from systemui.pkg. A zip that exists but is broken is
// reported through pkgs.reportError and also falls back.
class BootAnimation : public QObject
{
    Q_OBJECT
public:
    BootAnimation(PackageManager *pkgs, const QString &pkgDir, const QString &runtime, QObject *parent = nullptr);

    // {ok, source, width, height, fps, background, sound (start sound url or ""),
    //  parts: [{dir, count, pause, frames:[url...], sound:url or ""}]}
    Q_INVOKABLE QVariantMap load();

private:
    QString findZip() const;
    QString m_pkgDir, m_runtime;
    PackageManager *m_pkgs;
};
