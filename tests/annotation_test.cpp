#include "AnnotationManager.h"
#include <poppler-annotation.h>
#include <poppler-qt6.h>
#include <QGuiApplication>
#include <QPainter>
#include <QPdfWriter>
#include <QTemporaryDir>
#include <QDebug>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QTemporaryDir dir;
    if (!dir.isValid())
        return 1;
    const QString original = dir.filePath("original.pdf");
    const QString first = dir.filePath("first.pdf");
    const QString second = dir.filePath("second.pdf");
    {
        QPdfWriter writer(original);
        QPainter painter(&writer);
        painter.drawText(100, 100, "Original");
    }
    AnnotationManager manager;
    const QVariantList points{QVariantMap{{"x", 0.1}, {"y", 0.1}},
                              QVariantMap{{"x", 0.5}, {"y", 0.5}}};
    manager.addInk(0, points);
    manager.addText(0, 0.2, 0.2, "Anotación");
    if (!manager.dirty() || manager.annotations().size() != 2)
        return 2;
    manager.undo();
    if (!manager.canRedo() || manager.annotations().size() != 1)
        return 3;
    manager.redo();
    const int strokeId = manager.annotations().first().toMap().value("id").toInt();
    manager.eraseInks({strokeId});
    if (manager.annotations().size() != 1 || !manager.canUndo())
        return 11;
    manager.undo();
    if (manager.annotations().size() != 2)
        return 12;
    manager.redo();
    if (manager.annotations().size() != 1)
        return 13;
    manager.undo();
    QString error;
    if (!manager.save(original, {}, first, &error)) {
        qWarning() << error;
        return 4;
    }
    if (manager.dirty())
        return 5;
    auto doc = Poppler::Document::load(first);
    if (!doc || doc->page(0)->annotations().size() != 2)
        return 6;
    manager.clear();
    manager.loadOriginal(first, {});
    if (manager.annotations().size() != 2 || manager.dirty())
        return 7;
    manager.setProperty("drawingColor", QColor("#1e88e5"));
    manager.setProperty("drawingTool", 1);
    manager.setProperty("drawingWidth", 12);
    manager.addInk(0, points);
    const QVariantMap marker = manager.annotations().last().toMap();
    if (marker.value("color").toString() != "#1e88e5" ||
        marker.value("opacity").toDouble() != 0.35 ||
        marker.value("penWidth").toInt() != 12)
        return 14;
    manager.setProperty("fontFamily", QStringLiteral("DejaVu Sans"));
    manager.setProperty("fontSize", 18);
    manager.addText(0, 0.3, 0.3, "Segunda");
    const QVariantMap text = manager.annotations().last().toMap();
    if (text.value("fontFamily").toString() != "DejaVu Sans" ||
        text.value("fontSize").toInt() != 18 || text.value("color").toString() != "#1e88e5")
        return 16;
    if (!manager.save(first, {}, second, &error)) {
        qWarning() << error;
        return 8;
    }
    doc = Poppler::Document::load(second);
    if (!doc || doc->page(0)->annotations().size() != 4)
        return 9;
    bool markerFound = false;
    const auto savedAnnotations = doc->page(0)->annotations();
    for (const auto &annotation : savedAnnotations) {
        const auto style = annotation->style();
        if (annotation->subType() == Poppler::Annotation::AInk &&
            style.color().name() == "#1e88e5" &&
            qAbs(style.opacity() - 0.35) < 0.01 &&
            qAbs(style.width() - 12.0) < 0.01)
            markerFound = true;
    }
    if (!markerFound)
        return 15;
    if (manager.save(first, {}, first, &error))
        return 10;
    return 0;
}
