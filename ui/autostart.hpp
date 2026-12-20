#pragma once

#include <QString>
#include <functional>

class QObject;

namespace vocom {

enum class LoginMode { Off, Open, Filter };

inline constexpr char flatpakId[] = "com.iruixos.Vocom";
bool inVocomFlatpak();
LoginMode loginMode();
void requestLoginMode(LoginMode mode, QObject *parent, std::function<void(QString)> finished);

}
