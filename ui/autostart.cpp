#include "autostart.hpp"
#include "loginportal.hpp"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QSettings>
#include <QStandardPaths>
#include <utility>

namespace vocom {
namespace {
QString entryPath() {
    const auto config = QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation);
    return config.isEmpty() ? QString{} : QDir(config).filePath("autostart/vocom-login.desktop");
}

QString desktopValue(QString value) {
    value.replace('\\', "\\\\");
    value.replace('\t', "\\t");
    value.replace('\n', "\\n");
    value.replace('\r', "\\r");
    return value;
}

QString quotedExecutable(const QString &path) {
    QString argument = path;
    argument.replace('\\', "\\\\");
    argument.replace('"', "\\\"");
    argument.replace('`', "\\`");
    argument.replace('$', "\\$");
    argument.replace('%', "%%");
    return desktopValue('"' + argument + '"');
}
}

bool inVocomFlatpak() {
    return qgetenv("FLATPAK_ID") == flatpakId;
}

LoginMode loginMode() {
    if (inVocomFlatpak()) {
        const int value = QSettings().value("portalLoginMode", int(LoginMode::Off)).toInt();
        if (value == int(LoginMode::Filter)) return LoginMode::Filter;
        if (value == int(LoginMode::Open)) return LoginMode::Open;
        return LoginMode::Off;
    }
    const QString path = entryPath();
    if (!QFileInfo::exists(path)) return LoginMode::Off;
    QSettings entry(path, QSettings::IniFormat);
    entry.beginGroup("Desktop Entry");
    if (entry.value("Hidden", false).toBool()) return LoginMode::Off;
    const QString saved = entry.value("X-Vocom-LoginMode").toString();
    if (saved == "filter") return LoginMode::Filter;
    if (saved == "open") return LoginMode::Open;
    const QString command = entry.value("Exec").toString();
    if (command == "vocom --login-filter") return LoginMode::Filter;
    if (command == "vocom --login") return LoginMode::Open;
    return LoginMode::Off;
}

static bool writeDesktopEntry(LoginMode mode, QString &error) {
    error.clear();
    const QString path = entryPath();
    if (path.isEmpty()) {
        error = "Could not locate your desktop configuration directory.";
        return false;
    }
    const QFileInfo info(path);
    if (mode == LoginMode::Off) {
        if (!info.exists() && !info.isSymLink()) return true;
        QFile file(path);
        if (file.remove()) return true;
        error = QString("Could not remove %1. %2").arg(path, file.errorString());
        return false;
    }
    if (!QDir().mkpath(info.absolutePath())) {
        error = QString("Could not create %1. Check the directory permissions.").arg(info.absolutePath());
        return false;
    }

    const QString image = qEnvironmentVariable("APPIMAGE");
    QString executable = "vocom";
    QString check = "vocom";
    if (!image.isEmpty()) {
        if (!QDir::isAbsolutePath(image)) {
            error = "The AppImage path must be absolute to start Vocom at login.";
            return false;
        }
        check = desktopValue(image);
        // Some launchers check argv[0] before expanding literal percent signs.
        executable = QStringLiteral("/usr/bin/env -- ") + quotedExecutable(image);
        if (qgetenv("VOCOM_APPIMAGE_EXTRACTED") == "1")
            executable += " --appimage-extract-and-run";
    }
    QByteArray contents = "[Desktop Entry]\nType=Application\nName=Vocom\nIcon=vocom\nTerminal=false\n";
    contents += "TryExec=" + check.toUtf8() + "\nExec=" + executable.toUtf8();
    contents += mode == LoginMode::Filter ? " --login-filter\nX-Vocom-LoginMode=filter\n"
                                          : " --login\nX-Vocom-LoginMode=open\n";
    QSaveFile file(path);
    if (file.open(QIODevice::WriteOnly) && file.write(contents) == contents.size() && file.commit())
        return true;
    error = QString("Could not save %1. %2").arg(path, file.errorString());
    return false;
}

void requestLoginMode(LoginMode mode, QObject *parent, std::function<void(QString)> finished) {
    if (inVocomFlatpak()) {
        (new LoginPortalRequest(mode, parent, std::move(finished)))->start();
    } else {
        QString error;
        writeDesktopEntry(mode, error);
        finished(error);
    }
}

}
