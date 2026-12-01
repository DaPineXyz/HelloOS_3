#include "hardware.h"
#include <QDir>
#include <QFile>

static QString readSmall(const QString &path)
{
    QFile f(path);
    if (!f.open(QIODevice::ReadOnly)) return QString();
    return QString::fromUtf8(f.read(4096)).trimmed();
}

int Hardware::batteryPercent() const
{
    const QString root = "/sys/class/power_supply";
    const QStringList names = QDir(root).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
    for (const QString &n : names) {
        if (readSmall(root + "/" + n + "/type") != "Battery") continue;
        bool ok = false;
        const int v = readSmall(root + "/" + n + "/capacity").toInt(&ok);
        if (ok && v >= 0 && v <= 100) return v;
    }
    return -1;
}

bool Hardware::hasModem() const
{
    if (!QDir("/dev").entryList(QStringList() << "cdc-wdm*" << "ttyUSB*", QDir::System | QDir::Files).isEmpty())
        return true;
    return !QDir("/sys/class/net").entryList(QStringList() << "wwan*", QDir::Dirs | QDir::NoDotAndDotDot).isEmpty();
}

QString Hardware::kernelVersion() const
{
    const QStringList t = readSmall("/proc/version").split(' ');
    return t.size() >= 3 ? t.mid(0, 3).join(' ') : QString();
}
