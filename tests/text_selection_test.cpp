#include "PdfTextUtils.h"

#include <QGuiApplication>
#include <QPainter>
#include <QPdfDocument>
#include <QPdfWriter>
#include <QTemporaryDir>
#include <QDebug>

int main(int argc, char **argv)
{
    QGuiApplication app(argc, argv);
    QTemporaryDir dir;
    if (!dir.isValid())
        return 1;
    const QString file = dir.filePath("text.pdf");
    {
        QPdfWriter writer(file);
        writer.setResolution(72);
        QPainter painter(&writer);
        QFont font;
        font.setPointSize(18);
        painter.setFont(font);
        painter.drawText(QPointF(100, 100), QStringLiteral("Hola mundo"));
        painter.drawText(QPointF(100, 150), QStringLiteral("Café español"));
    }
    QPdfDocument document;
    if (document.load(file) != QPdfDocument::Error::None)
        return 2;
    const auto whole = document.getAllText(0);
    const int holaIndex = whole.text().indexOf(QStringLiteral("Hola"));
    const int mundoIndex = whole.text().indexOf(QStringLiteral("mundo"));
    if (holaIndex < 0 || mundoIndex < 0)
        return 3;
    const auto holaLetter = document.getSelectionAtIndex(0, holaIndex + 1, 1);
    const auto mundoLetter = document.getSelectionAtIndex(0, mundoIndex + 1, 1);
    if (PdfTextUtils::wordAt(&document, 0, holaLetter.boundingRectangle().center())
            .value("text").toString() != QLatin1String("Hola"))
        return 4;
    if (PdfTextUtils::wordAt(&document, 0, mundoLetter.boundingRectangle().center())
            .value("text").toString() != QLatin1String("mundo"))
        return 5;
    if (!PdfTextUtils::wordAt(&document, 0, QPointF(10, 10)).isEmpty() ||
        !PdfTextUtils::wordAt(&document, -1, QPointF(100, 100)).isEmpty())
        return 6;
    const int cafeIndex = whole.text().indexOf(QStringLiteral("Café"));
    if (cafeIndex < 0)
        return 7;
    const auto accent = document.getSelectionAtIndex(0, cafeIndex + 3, 1);
    if (PdfTextUtils::wordAt(&document, 0, accent.boundingRectangle().center())
            .value("text").toString() != QStringLiteral("Café"))
        return 8;
    return 0;
}
