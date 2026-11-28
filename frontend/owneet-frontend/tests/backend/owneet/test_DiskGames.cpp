// SPDX-License-Identifier: GPL-3.0-or-later
#include <QtTest/QtTest>

#include "owneet/DiskGames.h"
#include "owneet/Media.h"

#include <QDir>
#include <QFile>
#include <QTemporaryDir>


// The folder "Other" at the top of a disk (open item 37, approved demo 5.0.1a): found by any of its
// names, in any case, with its files counted in its sub-folders too; a new one in the console's language.
class test_DiskGames : public QObject {
    Q_OBJECT

private:
    static void write(const QString& path, int bytes)
    {
        QDir().mkpath(QFileInfo(path).path());
        QFile f(path);
        if (!f.open(QIODevice::WriteOnly))
            qFatal("cannot write %s", qPrintable(path));
        f.write(QByteArray(bytes, 'x'));
    }

private slots:
    void otherFolder()
    {
        QTemporaryDir disk;
        owneet::DiskGames games;
        QVERIFY(games.otherFolder(disk.path()).isEmpty());          // none
        QDir(disk.path()).mkpath(QStringLiteral("SONSTIGES"));
        QVERIFY(games.otherFolder(disk.path()).isEmpty());          // empty: nothing to copy
        write(disk.filePath(QStringLiteral("SONSTIGES/firmware.bin")), 10);
        write(disk.filePath(QStringLiteral("SONSTIGES/sub/boot.rom")), 5);
        const QVariantMap other = games.otherFolder(disk.path());
        QCOMPARE(other.value(QStringLiteral("dir")).toString(), disk.filePath(QStringLiteral("SONSTIGES")));
        QCOMPARE(other.value(QStringLiteral("files")).toInt(), 2);
        QCOMPARE(other.value(QStringLiteral("size")).toDouble(), 15.0);
        // a folder of another name is not it
        QTemporaryDir other_disk;
        write(other_disk.filePath(QStringLiteral("Others/a.bin")), 1);
        QVERIFY(games.otherFolder(other_disk.path()).isEmpty());
    }
    void otherFolderName()
    {
        owneet::DiskGames games;
        QCOMPARE(games.otherFolderName(QStringLiteral("it")), QStringLiteral("Altro"));
        QCOMPARE(games.otherFolderName(QStringLiteral("de-DE")), QStringLiteral("Sonstiges"));
        QCOMPARE(games.otherFolderName(QStringLiteral("fr")), QStringLiteral("Autres"));
        QCOMPARE(games.otherFolderName(QStringLiteral("es")), QStringLiteral("Otro"));
        QCOMPARE(games.otherFolderName(QStringLiteral("en")), QStringLiteral("Other"));
        for (const QString& lang : { "it", "de", "fr", "es", "en" })
            QVERIFY(owneet::DiskGames::otherNames().contains(games.otherFolderName(lang).toLower()));
    }
    // 6.6f (open item 43): the videos and music folders, then "Other"; empty folders left out
    void keptFolders()
    {
        QTemporaryDir disk;
        owneet::DiskGames games;
        write(disk.filePath(QStringLiteral("Movies/a.mkv")), 4);
        write(disk.filePath(QStringLiteral("Songs/b.flac")), 2);
        write(disk.filePath(QStringLiteral("Altro/c.bin")), 1);
        QDir().mkpath(disk.filePath(QStringLiteral("Musique")));
        write(disk.filePath(QStringLiteral("Giochi/d.exe")), 1);
        const QVariantList kept = games.keptFolders(disk.path());
        QCOMPARE(kept.size(), 3);
        QCOMPARE(kept[0].toMap().value(QStringLiteral("kind")).toString(), QStringLiteral("videos"));
        QCOMPARE(kept[0].toMap().value(QStringLiteral("dir")).toString(), disk.filePath(QStringLiteral("Movies")));
        QCOMPARE(kept[1].toMap().value(QStringLiteral("kind")).toString(), QStringLiteral("music"));
        QCOMPARE(kept[1].toMap().value(QStringLiteral("size")).toDouble(), 2.0);
        QCOMPARE(kept[2].toMap().value(QStringLiteral("kind")).toString(), QStringLiteral("other"));
    }
    void keptFolderName()
    {
        owneet::DiskGames games;
        QCOMPARE(games.keptFolderName(QStringLiteral("videos"), QStringLiteral("it")), QStringLiteral("Video"));
        QCOMPARE(games.keptFolderName(QStringLiteral("music"), QStringLiteral("de-DE")), QStringLiteral("Musik"));
        QCOMPARE(games.keptFolderName(QStringLiteral("other"), QStringLiteral("es")), QStringLiteral("Otro"));
        // every new name is one the Videos and Music pages read (and owneetd takes)
        for (const QString lang : { QStringLiteral("en"), QStringLiteral("it"), QStringLiteral("fr"), QStringLiteral("es"), QStringLiteral("de") }) {
            for (const QString kind : { QStringLiteral("videos"), QStringLiteral("music") })
                QVERIFY(owneet::Media::folderNames(kind).contains(games.keptFolderName(kind, lang).toLower()));
        }
    }
};


QTEST_MAIN(test_DiskGames)
#include "test_DiskGames.moc"
