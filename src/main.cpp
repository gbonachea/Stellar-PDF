#include "PdfController.h"
#include "PrintManager.h"
#include "SettingsManager.h"
#include "AnnotationManager.h"

#include <QApplication>
#include <QFileInfo>
#include <QIcon>
#include <QPalette>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QUrl>

int main(int argc, char *argv[])
{
    qputenv("QT_QUICK_CONTROLS_STYLE", "Fusion");
    QApplication app(argc, argv);
    QApplication::setStyle(QStringLiteral("Fusion"));
    QPalette darkPalette;
    darkPalette.setColor(QPalette::Window, QColor("#2B2B2B"));
    darkPalette.setColor(QPalette::WindowText, QColor("#FFFFFF"));
    darkPalette.setColor(QPalette::Base, QColor("#252525"));
    darkPalette.setColor(QPalette::AlternateBase, QColor("#333333"));
    darkPalette.setColor(QPalette::ToolTipBase, QColor("#404040"));
    darkPalette.setColor(QPalette::ToolTipText, QColor("#FFFFFF"));
    darkPalette.setColor(QPalette::Text, QColor("#FFFFFF"));
    darkPalette.setColor(QPalette::Button, QColor("#3B3B3B"));
    darkPalette.setColor(QPalette::ButtonText, QColor("#E8EAED"));
    darkPalette.setColor(QPalette::BrightText, QColor("#FFFFFF"));
    darkPalette.setColor(QPalette::Highlight, QColor("#79A9FF"));
    darkPalette.setColor(QPalette::HighlightedText, QColor("#1C1C1C"));
    darkPalette.setColor(QPalette::PlaceholderText, QColor("#9A9A9A"));
    darkPalette.setColor(QPalette::Disabled, QPalette::Text, QColor("#888888"));
    darkPalette.setColor(QPalette::Disabled, QPalette::ButtonText, QColor("#888888"));
    darkPalette.setColor(QPalette::Disabled, QPalette::WindowText, QColor("#888888"));
    QApplication::setPalette(darkPalette);
    app.setWindowIcon(QIcon(QStringLiteral(":/assets/icons/stellarpdf.png")));
    app.setDesktopFileName(QStringLiteral("stellar-pdf"));
    QCoreApplication::setOrganizationName(QStringLiteral("StellarPDF"));
    QCoreApplication::setOrganizationDomain(QStringLiteral("stellarpdf.local"));
    QCoreApplication::setApplicationName(QStringLiteral("StellarPDF"));
    QCoreApplication::setApplicationVersion(QStringLiteral("1.0.0"));

    SettingsManager settings;
    PrintManager printManager;
    AnnotationManager annotations;
    PdfController controller(&settings, &printManager, &annotations);

    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty(QStringLiteral("controller"), &controller);
    engine.rootContext()->setContextProperty(QStringLiteral("settings"), &settings);
    engine.rootContext()->setContextProperty(QStringLiteral("annotations"), &annotations);
    engine.rootContext()->setContextProperty(QStringLiteral("appVersion"),
                                             controller.appVersion());

    const QUrl qmlUrl(QStringLiteral("qrc:/qml/Main.qml"));
    QObject::connect(&engine, &QQmlApplicationEngine::objectCreationFailed,
                     &app, []() { QCoreApplication::exit(-1); },
                     Qt::QueuedConnection);
    engine.load(qmlUrl);
    if (engine.rootObjects().isEmpty())
        return -1;

    // Abrir el primer PDF pasado por línea de comandos.
    const QStringList args = QCoreApplication::arguments();
    for (int i = 1; i < args.size(); ++i) {
        const QString &arg = args.at(i);
        if (arg.startsWith(QLatin1Char('-')))
            continue;
        if (arg.endsWith(QStringLiteral(".pdf"), Qt::CaseInsensitive) && QFileInfo::exists(arg)) {
            controller.openFile(arg);
            break;
        }
    }

    return app.exec();
}
