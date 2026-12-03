#include "zipreader.h"
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <zlib.h>

namespace {
constexpr qint64 kMaxEntry = 64 * 1024 * 1024;
constexpr qint64 kMaxTotal = 256 * 1024 * 1024;

quint16 u16(const QByteArray &b, int o) { return quint16(uchar(b[o])) | quint16(uchar(b[o + 1])) << 8; }
quint32 u32(const QByteArray &b, int o) { return quint32(u16(b, o)) | quint32(u16(b, o + 2)) << 16; }
}

bool ZipReader::extractAll(const QString &zipFile, const QString &destDir, QString *err)
{
    QFile f(zipFile);
    if (!f.open(QIODevice::ReadOnly)) { *err = "can't open " + zipFile; return false; }
    const QByteArray z = f.readAll();
    if (z.size() < 22) { *err = "not a zip file"; return false; }

    // End of central directory record: scan backwards for its signature.
    int eocd = -1;
    for (int i = z.size() - 22; i >= 0 && i >= z.size() - 22 - 65535; --i)
        if (u32(z, i) == 0x06054b50) { eocd = i; break; }
    if (eocd < 0) { *err = "not a zip file (no end record)"; return false; }
    const int count = u16(z, eocd + 10);
    qint64 pos = u32(z, eocd + 16);
    if (count == 0xFFFF || pos == 0xFFFFFFFF) { *err = "zip64 archives are not supported"; return false; }

    QDir().mkpath(destDir);
    qint64 total = 0;
    for (int n = 0; n < count; ++n) {
        if (pos + 46 > z.size() || u32(z, pos) != 0x02014b50) { *err = "corrupt central directory"; return false; }
        const quint16 flags = u16(z, pos + 8), method = u16(z, pos + 10);
        const quint32 crc = u32(z, pos + 16), csize = u32(z, pos + 20), usize = u32(z, pos + 24);
        const int nlen = u16(z, pos + 28), elen = u16(z, pos + 30), clen = u16(z, pos + 32);
        const qint64 local = u32(z, pos + 42);
        QString name = QString::fromUtf8(z.mid(pos + 46, nlen));
        pos += 46 + nlen + elen + clen;

        if (flags & 1) { *err = name + ": encrypted entries are not supported"; return false; }
        name.replace('\\', '/');
        while (name.startsWith("./")) name = name.mid(2);
        if (name.startsWith('/') || name.split('/').contains("..")) { *err = "unsafe path in zip: " + name; return false; }
        if (name.endsWith('/')) { QDir().mkpath(destDir + "/" + name); continue; }
        if (name.isEmpty()) continue;
        if (usize > kMaxEntry || (total += usize) > kMaxTotal) { *err = "zip is too large"; return false; }

        if (local + 30 > z.size() || u32(z, local) != 0x04034b50) { *err = name + ": corrupt entry header"; return false; }
        const qint64 data = local + 30 + u16(z, local + 26) + u16(z, local + 28);
        if (data + csize > z.size()) { *err = name + ": archive is truncated"; return false; }

        QByteArray out;
        if (method == 0) {
            out = z.mid(data, csize);
        } else if (method == 8) {
            out.resize(int(usize));
            z_stream s{};
            if (inflateInit2(&s, -MAX_WBITS) != Z_OK) { *err = "zlib init failed"; return false; }
            s.next_in = reinterpret_cast<Bytef *>(const_cast<char *>(z.constData() + data));
            s.avail_in = csize;
            s.next_out = reinterpret_cast<Bytef *>(out.data());
            s.avail_out = usize;
            const int r = inflate(&s, Z_FINISH);
            inflateEnd(&s);
            if (r != Z_STREAM_END || s.total_out != usize) { *err = name + ": can't decompress"; return false; }
        } else {
            *err = name + ": unsupported compression method " + QString::number(method);
            return false;
        }
        if (quint32(out.size()) != usize ||
            quint32(crc32(0, reinterpret_cast<const Bytef *>(out.constData()), uInt(out.size()))) != crc) {
            *err = name + ": CRC check failed"; return false;
        }

        const QString path = destDir + "/" + name;
        QDir().mkpath(QFileInfo(path).absolutePath());
        QFile o(path);
        if (!o.open(QIODevice::WriteOnly) || o.write(out) != out.size()) { *err = "can't write " + path; return false; }
    }
    return true;
}
