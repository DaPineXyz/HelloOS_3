#include "hardware.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>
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

bool Hardware::batteryCharging() const
{
    const QString root = "/sys/class/power_supply";
    const QStringList names = QDir(root).entryList(QDir::Dirs | QDir::NoDotAndDotDot, QDir::Name);
    for (const QString &n : names) {
        if (readSmall(root + "/" + n + "/type") != "Battery") continue;
        const QString st = readSmall(root + "/" + n + "/status");
        return st == "Charging" || st == "Full";
    }
    return false;
}

static QString rfType(const QString &t) { return t == "wifi" ? "wlan" : t; }

int Hardware::radioState(const QString &type) const
{
    const QString want = rfType(type);
    int state = -1;
    const QStringList kills = QDir("/sys/class/rfkill").entryList(QStringList() << "rfkill*", QDir::Dirs);
    for (const QString &k : kills) {
        const QString d = "/sys/class/rfkill/" + k + "/";
        if (readSmall(d + "type") != want) continue;
        if (readSmall(d + "soft") == "0" && readSmall(d + "hard") == "0") return 1;
        state = 0;
    }
    return state;
}

bool Hardware::setRadio(const QString &type, bool on)
{
    QProcess p;
    p.start("rfkill", QStringList() << (on ? "unblock" : "block") << rfType(type));
    return p.waitForFinished(2000) && p.exitStatus() == QProcess::NormalExit && p.exitCode() == 0;
}

int Hardware::airplane() const
{
    bool any = false;
    const QStringList kills = QDir("/sys/class/rfkill").entryList(QStringList() << "rfkill*", QDir::Dirs);
    for (const QString &k : kills) {
        const QString d = "/sys/class/rfkill/" + k + "/";
        const QString t = readSmall(d + "type");
        if (t != "wlan" && t != "bluetooth" && t != "wwan") continue;
        any = true;
        if (readSmall(d + "soft") == "0") return 0;
    }
    return any ? 1 : -1;
}

bool Hardware::setAirplane(bool on) { return setRadio("all", !on); }

int Hardware::brightness() const
{
    const QStringList bl = QDir("/sys/class/backlight").entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &n : bl) {
        const QString d = "/sys/class/backlight/" + n + "/";
        const int max = readSmall(d + "max_brightness").toInt();
        if (max > 0) return qRound(readSmall(d + "brightness").toInt() * 100.0 / max);
    }
    return -1;
}

bool Hardware::setBrightness(int percent)
{
    const QStringList bl = QDir("/sys/class/backlight").entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &n : bl) {
        const QString d = "/sys/class/backlight/" + n + "/";
        const int max = readSmall(d + "max_brightness").toInt();
        if (max <= 0) continue;
        QFile f(d + "brightness");
        if (!f.open(QIODevice::WriteOnly)) return false;
        return f.write(QByteArray::number(qMax(1, qRound(qBound(0, percent, 100) * max / 100.0)))) > 0;
    }
    return false;
}

static int bars(int percent) { return percent <= 0 ? 0 : percent < 25 ? 1 : percent < 50 ? 2 : percent < 75 ? 3 : 4; }

int Hardware::wifiLevel() const
{
    const QStringList nets = QDir("/sys/class/net").entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &n : nets) {
        if (!QDir("/sys/class/net/" + n + "/wireless").exists()) continue;
        if (readSmall("/sys/class/net/" + n + "/operstate") != "up") continue;
        for (const QString &line : readSmall("/proc/net/wireless").split('\n')) {      // "wlan0: 0000 54. -56. -256 ..."
            const QString l = line.trimmed();
            if (!l.startsWith(n + ":")) continue;
            const QStringList f = l.mid(n.size() + 1).simplified().split(' ');
            if (f.size() > 1) return bars(qRound(qBound(0.0, f[1].toDouble() * 100.0 / 70.0, 100.0)));
        }
        return 0;                                                     // connected, driver gives no quality
    }
    return -1;
}

int Hardware::signalLevel() const
{
    if (!hasModem()) return -1;
    QProcess p;
    p.start("mmcli", QStringList() << "-m" << "any" << "-J");
    if (!p.waitForFinished(1500) || p.exitCode() != 0) return -1;
    const QJsonObject g = QJsonDocument::fromJson(p.readAllStandardOutput()).object()
        .value("modem").toObject().value("generic").toObject();
    const QJsonValue q = g.value("signal-quality").toObject().value("value");
    return q.isUndefined() ? -1 : bars(q.toString().toInt());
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
