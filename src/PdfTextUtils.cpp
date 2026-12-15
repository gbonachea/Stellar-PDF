#include "PdfTextUtils.h"

#include <QPdfDocument>
#include <QPdfSelection>
#include <QTextBoundaryFinder>
#include <QtMath>

QVariantMap PdfTextUtils::wordAt(QPdfDocument *document, int page, const QPointF &point)
{
    if (!document || document->status() != QPdfDocument::Status::Ready ||
        page < 0 || page >= document->pageCount())
        return {};
    const auto all = document->getAllText(page);
    if (!all.isValid() || all.text().isEmpty())
        return {};

    // Buscar primero la línea que contiene el punto para limitar el trabajo a
    // sus palabras. Las coordenadas y los polígonos de Qt PDF están en puntos.
    QRectF line;
    for (const QPolygonF &polygon : all.bounds()) {
        const QRectF bounds = polygon.boundingRect();
        if (bounds.adjusted(-1, -1, 1, 1).contains(point)) {
            line = bounds;
            break;
        }
    }
    if (line.isEmpty())
        return {};
    const auto lineSelection = document->getSelection(
        page, QPointF(line.left() + 0.5, point.y()),
        QPointF(line.right() - 0.5, point.y()));
    const int firstIndex = lineSelection.isValid() ? lineSelection.startIndex() : 0;
    const int lastIndex = lineSelection.isValid() ? lineSelection.endIndex() : all.text().size();

    const QString text = all.text();
    QTextBoundaryFinder finder(QTextBoundaryFinder::Word, text);
    int start = 0;
    finder.toStart();
    while (true) {
        const int end = finder.toNextBoundary();
        if (end < 0)
            break;
        if (end > firstIndex && start < lastIndex) {
            const QString segment = text.mid(start, end - start);
            bool hasWordCharacter = false;
            for (const QChar character : segment) {
                if (character.isLetterOrNumber()) {
                    hasWordCharacter = true;
                    break;
                }
            }
            if (hasWordCharacter) {
                const auto selection = document->getSelectionAtIndex(page, start, end - start);
                for (const QPolygonF &polygon : selection.bounds()) {
                    if (polygon.boundingRect().adjusted(-1, -1, 1, 1).contains(point)) {
                        return {{"text", selection.text()},
                                {"bounds", QVariant::fromValue(selection.bounds())}};
                    }
                }
            }
        }
        if (start > lastIndex)
            break;
        start = end;
    }
    return {};
}
