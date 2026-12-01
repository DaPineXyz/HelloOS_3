#pragma once
#include <QObject>
#include <QString>

// Thin, honest view of the hardware. Nothing here invents values:
// when a thing isn't there, the answer says so and QML shows an error dialog.
class Hardware : public QObject
{
    Q_OBJECT
public:
    explicit Hardware(QObject *parent = nullptr) : QObject(parent) {}
    Q_INVOKABLE int batteryPercent() const;    // 0..100, or -1 if no battery was found
    Q_INVOKABLE bool hasModem() const;         // heuristic: cdc-wdm / ttyUSB / wwan*
    Q_INVOKABLE QString kernelVersion() const; // "Linux version x.y.z", or "" if unreadable
};
