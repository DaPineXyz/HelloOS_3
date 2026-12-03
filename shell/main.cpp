#include <QGuiApplication>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QFontDatabase>
#include <QFont>
#include <QDir>
#include <QUrl>
#include <cstdio>
#include "packagemanager.h"
#include "hardware.h"
#include "bootanimation.h"
#include "tintprovider.h"

// HelloOS shell host. It owns no UI: it unpacks the .pkg files and loads
// systemui.pkg, which in turn loads launcher.pkg and the apps.
int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);

    const QString pkgDir  = qEnvironmentVariable("HELLOOS_PKG_DIR", HELLOOS_PKG_DIR);
    const QString runtime = qEnvironmentVariable("HELLOOS_RUNTIME", QDir::tempPath() + "/helloos");

    PackageManager pkgs;
    if (!pkgs.loadAll(pkgDir, runtime)) {
        std::fprintf(stderr, "HelloOS: systemui.pkg not found or invalid in %s\n", qPrintable(pkgDir));
        return 2;
    }

    // Droid Sans ships inside systemui.pkg. No font -> tell the user, keep the system font.
    const QString fontPath = pkgs.assetPath("systemui", "assets/fonts/DroidSans.ttf");
    if (!fontPath.isEmpty() && QFontDatabase::addApplicationFont(fontPath) >= 0) {
        QFont f("Droid Sans");
        f.setPixelSize(16);
        app.setFont(f);
    } else {
        pkgs.reportError("res:font", "Missing resource",
                         "Droid Sans (systemui.pkg: assets/fonts/DroidSans.ttf) could not be loaded.\n"
                         "Using the system font instead.");
    }

    Hardware hw;
    BootAnimation bootanim(&pkgs, pkgDir, runtime);
    QQmlApplicationEngine engine;
    engine.addImageProvider("tint", new TintProvider);               // themed (recoloured) icons
    engine.addImportPath(pkgs.importPath());                       // HelloOS.UI lives here
    engine.rootContext()->setContextProperty("pkgs", &pkgs);
    engine.rootContext()->setContextProperty("hw", &hw);
    engine.rootContext()->setContextProperty("bootanim", &bootanim);
    engine.rootContext()->setContextProperty("devMode", qEnvironmentVariableIsSet("HELLOOS_DEV"));
    engine.load(QUrl::fromLocalFile(pkgs.entryPath("systemui")));
    if (engine.rootObjects().isEmpty()) {
        std::fprintf(stderr, "HelloOS: systemui failed to load (is framework.pkg installed?)\n");
        return 3;
    }
    return app.exec();
}
