#include "AnnotationManager.h"
#include "PdfController.h"
#include "PrintManager.h"
#include "SettingsManager.h"

#include <QApplication>
#include <QClipboard>
#include <QPainter>
#include <QPdfDocument>
#include <QPdfWriter>
#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQuickItem>
#include <QQuickWindow>
#include <QTemporaryDir>
#include <QTest>
#include <QDebug>

static QQuickItem *findVisibleItem(QQuickItem *item, const QString &name)
{
    if (item->objectName() == name && item->isVisible())
        return item;
    for (QQuickItem *child : item->childItems())
        if (auto *match = findVisibleItem(child, name))
            return match;
    return nullptr;
}

static QQuickItem *findVisibleText(QQuickItem *item, const QString &text)
{
    if (item->isVisible() && item->property("text").toString() == text &&
        item->property("enabled").toBool())
        return item;
    for (QQuickItem *child : item->childItems())
        if (auto *match = findVisibleText(child, text))
            return match;
    return nullptr;
}

static bool doubleClickWord(QQuickWindow *window, QPdfDocument &document,
                            int page, const QString &expected)
{
    QQuickItem *paper = nullptr;
    QQuickItem *tools = nullptr;
    for (int i = 0; i < 30 && (!paper || !tools); ++i) {
        QTest::qWait(50);
        paper = findVisibleItem(window->contentItem(), QStringLiteral("pdfPagePaper-%1").arg(page));
        tools = findVisibleItem(window->contentItem(), QStringLiteral("textSelectionTools-%1").arg(page));
    }
    if (!paper || !tools) {
        qWarning() << "No se encontró la página o su capa de selección:" << page;
        return false;
    }
    const int index = document.getAllText(page).text().indexOf(expected);
    if (index < 0) {
        qWarning() << "No se encontró el texto esperado en el documento:" << expected;
        return false;
    }
    const QPointF point = document.getSelectionAtIndex(page, index + 1, 1).boundingRectangle().center();
    const QSizeF size = document.pagePointSize(page);
    const QPoint mouse = paper->mapToScene(QPointF(point.x() * paper->width() / size.width(),
                                                   point.y() * paper->height() / size.height())).toPoint();
    if (!window->geometry().contains(window->mapToGlobal(mouse))) {
        qWarning() << "La palabra está fuera de la ventana:" << mouse << window->geometry();
        return false;
    }
    QTest::mouseMove(window, mouse, 50);
    QTest::qWait(100);
    QTest::mouseClick(window, Qt::LeftButton, {}, mouse);
    QTest::mouseDClick(window, Qt::LeftButton, {}, mouse);
    QTest::qWait(100);
    if (tools->property("wordText").toString() != expected) {
        qWarning() << "El doble clic seleccionó" << tools->property("wordText")
                   << "en vez de" << expected << "posición" << mouse;
        return false;
    }
    if (!window->isActive()) {
        window->requestActivate();
        if (!QTest::qWaitForWindowActive(window, 5000)) {
            qWarning() << "La ventana perdió el foco tras la selección.";
            return false;
        }
    }
    QApplication::clipboard()->clear();
    QTest::keyClick(window, Qt::Key_C, Qt::ControlModifier);
    for (int i = 0; i < 20 && QApplication::clipboard()->text() != expected; ++i)
        QTest::qWait(50);
    if (QApplication::clipboard()->text() != expected) {
        qWarning() << "La copia al portapapeles no coincide con la selección:"
                   << QApplication::clipboard()->text() << "foco:" << window->activeFocusItem()
                   << "ventana activa:" << window->isActive();
        return false;
    }
    QTest::mouseClick(window, Qt::RightButton, {}, mouse);
    QTest::qWait(50);
    const QObject *menu = tools->findChild<QObject *>(QStringLiteral("textSelectionMenu"));
    if (!menu || !menu->property("visible").toBool()) {
        qWarning() << "No se abrió el menú contextual.";
        return false;
    }
    return true;
}

int main(int argc, char **argv)
{
    QTemporaryDir dir;
    if (!dir.isValid())
        return 1;
    qputenv("XDG_CONFIG_HOME", dir.path().toUtf8());
    QApplication app(argc, argv);
    QCoreApplication::setOrganizationName("StellarPDFTest");
    QCoreApplication::setApplicationName("SelectionTest");
    const QString file = dir.filePath("selection.pdf");
    {
        QPdfWriter writer(file);
        writer.setResolution(72);
        QPainter painter(&writer);
        QFont font;
        font.setPointSize(28);
        painter.setFont(font);
        painter.drawText(QPointF(100, 200), QStringLiteral("Hola mundo"));
        writer.newPage();
        painter.drawText(QPointF(100, 200), QStringLiteral("Segunda página"));
    }
    QPdfDocument document;
    if (document.load(file) != QPdfDocument::Error::None)
        return 2;
    SettingsManager settings;
    AnnotationManager annotations;
    PrintManager printManager;
    PdfController controller(&settings, &printManager, &annotations);
    QQmlApplicationEngine engine;
    engine.rootContext()->setContextProperty("controller", &controller);
    engine.rootContext()->setContextProperty("settings", &settings);
    engine.rootContext()->setContextProperty("annotations", &annotations);
    engine.rootContext()->setContextProperty("appVersion", controller.appVersion());
    engine.load(QUrl(QStringLiteral("qrc:/qml/Main.qml")));
    if (engine.rootObjects().isEmpty())
        return 3;
    auto *window = qobject_cast<QQuickWindow *>(engine.rootObjects().first());
    if (!window)
        return 4;
    if (!QTest::qWaitForWindowExposed(window, 5000)) {
        qWarning() << "La ventana no llegó a mostrarse.";
        return 13;
    }
    window->requestActivate();
    if (!QTest::qWaitForWindowActive(window, 5000)) {
        qWarning() << "La ventana no recibió el foco para probar los atajos.";
        return 14;
    }
    controller.openFile(file);
    QTest::qWait(400);
    if (!doubleClickWord(window, document, 0, QStringLiteral("Hola")))
        return 5;
    QQuickItem *findItem = findVisibleText(window->contentItem(), QStringLiteral("Buscar en el documento"));
    if (!findItem)
        return 8;
    QTest::mouseClick(window, Qt::LeftButton, {}, findItem->mapToScene(
                          QPointF(findItem->width() / 2, findItem->height() / 2)).toPoint());
    QTest::qWait(100);
    QQuickItem *search = findVisibleItem(window->contentItem(), QStringLiteral("searchBar"));
    if (!search || search->property("text").toString() != QLatin1String("Hola"))
        return 9;
    QTest::keyClick(window, Qt::Key_Escape);
    QTest::qWait(100);
    QQuickItem *paper = findVisibleItem(window->contentItem(), QStringLiteral("pdfPagePaper-0"));
    QQuickItem *tools = findVisibleItem(window->contentItem(), QStringLiteral("textSelectionTools-0"));
    if (!paper || !tools)
        return 10;
    const QSizeF pageSize = document.pagePointSize(0);
    const QPointF first = document.getSelectionAtIndex(0, 0, 1).boundingRectangle().center();
    const QPointF last = document.getSelectionAtIndex(0, 7, 1).boundingRectangle().center();
    const QPoint from = paper->mapToScene(QPointF(first.x() * paper->width() / pageSize.width(),
                                                   first.y() * paper->height() / pageSize.height())).toPoint();
    const QPoint to = paper->mapToScene(QPointF(last.x() * paper->width() / pageSize.width(),
                                                 last.y() * paper->height() / pageSize.height())).toPoint();
    QTest::mousePress(window, Qt::LeftButton, {}, from);
    for (int i = 1; i <= 10; ++i)
        QTest::mouseMove(window, from + (to - from) * i / 10, 10);
    QTest::mouseRelease(window, Qt::LeftButton, {}, to);
    QTest::qWait(100);
    const QString selected = tools->property("selectedText").toString();
    if (!selected.contains(QLatin1String("Hola")))
        return 11;
    QApplication::clipboard()->clear();
    QTest::keyClick(window, Qt::Key_C, Qt::ControlModifier);
    for (int i = 0; i < 20 && QApplication::clipboard()->text() != selected; ++i)
        QTest::qWait(50);
    if (QApplication::clipboard()->text() != selected)
        return 12;
    auto *viewer = window->findChild<QObject *>(QStringLiteral("pdfViewer"));
    if (!viewer || !QMetaObject::invokeMethod(viewer, "setTwoPageMode", Q_ARG(QVariant, true)))
        return 6;
    QTest::qWait(400);
    if (!doubleClickWord(window, document, 1, QStringLiteral("Segunda")))
        return 7;
    return 0;
}
