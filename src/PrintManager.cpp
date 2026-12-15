#include "PrintManager.h"

#include <QGuiApplication>
#include <QPageLayout>
#include <QPainter>
#include <QPdfDocument>
#include <QPdfDocumentRenderOptions>
#include <QPointer>
#include <QPrintDialog>
#include <QPrinter>

#include <cmath>

PrintManager::PrintManager(QObject *parent)
    : QObject(parent)
{
}

bool PrintManager::printDocument(QObject *doc, int rotation)
{
    auto *pdfDoc = qobject_cast<QPdfDocument *>(doc);
    if (!pdfDoc || pdfDoc->pageCount() <= 0)
        return false;

    QPrinter printer(QPrinter::HighResolution);
    printer.setDocName(QStringLiteral("Stellar PDF"));
    const QSizeF firstPage = pdfDoc->pagePointSize(0);
    const bool swapped = (rotation % 180) != 0;
    const bool landscape = swapped ? (firstPage.height() > firstPage.width())
                                   : (firstPage.width() > firstPage.height());
    printer.setPageOrientation(landscape ? QPageLayout::Landscape : QPageLayout::Portrait);

    QPrintDialog dialog(&printer, nullptr);
    dialog.setWindowTitle(tr("Imprimir documento PDF"));
    if (dialog.exec() != QDialog::Accepted)
        return false;

    return renderToPrinter(pdfDoc, printer, rotation);
}

bool PrintManager::printToPdf(QObject *doc, const QString &outputFile, int rotation)
{
    auto *pdfDoc = qobject_cast<QPdfDocument *>(doc);
    if (!pdfDoc || pdfDoc->pageCount() <= 0 || outputFile.isEmpty())
        return false;

    QPrinter printer(QPrinter::HighResolution);
    printer.setOutputFormat(QPrinter::PdfFormat);
    printer.setOutputFileName(outputFile);
    const QSizeF firstPage = pdfDoc->pagePointSize(0);
    const bool swapped = (rotation % 180) != 0;
    const bool landscape = swapped ? (firstPage.height() > firstPage.width())
                                   : (firstPage.width() > firstPage.height());
    printer.setPageOrientation(landscape ? QPageLayout::Landscape : QPageLayout::Portrait);
    printer.setDocName(QStringLiteral("Stellar PDF"));

    return renderToPrinter(pdfDoc, printer, rotation);
}

bool PrintManager::renderToPrinter(QPdfDocument *doc, QPrinter &printer, int rotation)
{
    QPainter painter;
    if (!painter.begin(&printer))
        return false;

    QPdfDocumentRenderOptions options;
    const int normalized = ((rotation % 360) + 360) % 360;
    options.setRotation(static_cast<QPdfDocumentRenderOptions::Rotation>((normalized / 90) & 3));
    options.setRenderFlags(QPdfDocumentRenderOptions::RenderFlag::Annotations);

    const int pages = doc->pageCount();
    // 150 DPI es un compromiso razonable entre calidad y memoria.
    constexpr qreal kRenderDpi = 150.0;

    for (int page = 0; page < pages; ++page) {
        QSizeF points = doc->pagePointSize(page);
        if (normalized % 180 != 0)
            points.transpose();
        if (points.width() <= 0 || points.height() <= 0)
            continue;

        const QSize imageSize(qMax(1, static_cast<int>(std::ceil(points.width() * kRenderDpi / 72.0))),
                              qMax(1, static_cast<int>(std::ceil(points.height() * kRenderDpi / 72.0))));
        const QImage image = doc->render(page, imageSize, options);
        if (image.isNull())
            continue;

        const QRect viewport = painter.viewport();
        QSize targetSize = image.size();
        targetSize.scale(viewport.size(), Qt::KeepAspectRatio);
        if (targetSize.isEmpty())
            continue;

        const int x = viewport.x() + (viewport.width() - targetSize.width()) / 2;
        const int y = viewport.y() + (viewport.height() - targetSize.height()) / 2;

        painter.save();
        painter.setViewport(x, y, targetSize.width(), targetSize.height());
        painter.setWindow(image.rect());
        painter.drawImage(image.rect(), image);
        painter.restore();

        if (page < pages - 1 && !printer.newPage())
            break;
    }

    painter.end();
    return true;
}
