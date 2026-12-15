#pragma once

#include <QPointF>
#include <QVariantMap>

class QPdfDocument;

namespace PdfTextUtils {
QVariantMap wordAt(QPdfDocument *document, int page, const QPointF &point);
}
