#pragma once

class KDBusService;
class QWidget;

namespace vocom {

KDBusService *claimGuiInstance();
void connectGuiActivation(KDBusService *service, QWidget &panel);

}
