#pragma once
#include <QObject>
#include <QString>

// Thin, honest view of the hardware. Nothing here invents values:
// when a thing isn't there, the answer says so and QML shows an error dialog.
class Hardware : public QObject
{
    Q_OBJECT
signals:
    void incomingCall(const QString &number);  // to be emitted by the modem backend (not wired yet)
    void callEnded();
public:
    explicit Hardware(QObject *parent = nullptr) : QObject(parent) {}
    Q_INVOKABLE int batteryPercent() const;    // 0..100, or -1 if no battery was found
    Q_INVOKABLE bool batteryCharging() const;  // status "Charging" or "Full" (= on external power)
    Q_INVOKABLE int radioState(const QString &type) const;  // "wifi" | "bluetooth": -1 none, 0 off, 1 on (rfkill)
    Q_INVOKABLE bool setRadio(const QString &type, bool on);
    Q_INVOKABLE int airplane() const;                       // -1 no radios, 1 all blocked, 0 otherwise
    Q_INVOKABLE bool setAirplane(bool on);
    Q_INVOKABLE int brightness() const;                     // 0..100, -1 = no backlight
    Q_INVOKABLE bool setBrightness(int percent);
    Q_INVOKABLE int wifiLevel() const;         // -1 = no connected Wi-Fi, else 0..4 (link quality)
    Q_INVOKABLE int signalLevel() const;       // -1 = no modem / no reading, else 0..4 (ModemManager)
    Q_INVOKABLE bool hasModem() const;         // heuristic: cdc-wdm / ttyUSB / wwan*
    Q_INVOKABLE QString kernelVersion() const; // "Linux version x.y.z", or "" if unreadable
};
