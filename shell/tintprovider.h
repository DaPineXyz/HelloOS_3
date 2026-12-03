#pragma once
#include <QColor>
#include <QImage>
#include <QImageReader>
#include <QPainter>
#include <QQuickImageProvider>
#include <QUrl>

// image://tint/<rrggbb or aarrggbb>/<percent-encoded file path>
// Loads a PNG/SVG and repaints every pixel in one colour, keeping the alpha. This is how the status bar,
// nav bar and battery are themed (white on dark screens, black on light ones) without shaders, so it
// also works with the software renderer. Used through HelloOS.UI's ThemedImage.
class TintProvider : public QQuickImageProvider
{
public:
    TintProvider() : QQuickImageProvider(QQuickImageProvider::Image) {}
    QImage requestImage(const QString &id, QSize *size, const QSize &requested) override
    {
        const int s = id.indexOf('/');
        if (s < 0) return QImage();
        const QColor c("#" + id.left(s));
        QImageReader r(QUrl::fromPercentEncoding(id.mid(s + 1).toUtf8()));
        if (requested.width() > 0 && requested.height() > 0 && r.format().startsWith("svg"))
            r.setScaledSize(requested);                       // crisp vectors at the requested size
        QImage img = r.read();
        if (img.isNull() || !c.isValid()) return QImage();
        img = img.convertToFormat(QImage::Format_ARGB32_Premultiplied);
        QPainter p(&img);
        p.setCompositionMode(QPainter::CompositionMode_SourceIn);
        p.fillRect(img.rect(), c);
        p.end();
        *size = img.size();
        return img;
    }
};
