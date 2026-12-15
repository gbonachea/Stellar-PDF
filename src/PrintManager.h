#ifndef PRINTMANAGER_H
#define PRINTMANAGER_H

#include <QObject>

class QPdfDocument;

/**
 * @brief Impresión de documentos mediante QPrinter (Qt Print Support / CUPS).
 *
 * El documento se pasa como QObject* porque desde QML se entrega la instancia
 * QML `PdfDocument` (subclase de QPdfDocument) y QML no puede declarar tipos
 * C++ arbitrarios en las firmas invocables desde QML.
 */
class PrintManager : public QObject
{
    Q_OBJECT

public:
    explicit PrintManager(QObject *parent = nullptr);
    ~PrintManager() override = default;

    /**
     * @brief Muestra el diálogo nativo de impresión e imprime todas las páginas.
     * @param doc Instancia de QPdfDocument (o QQuickPdfDocument).
     * @param rotation Rotación actual de la vista en grados (0, 90, 180, 270).
     * @return true si se envió el trabajo de impresión; false si se canceló o falló.
     */
    Q_INVOKABLE bool printDocument(QObject *doc, int rotation = 0);

    /**
     * @brief Imprime el documento en un archivo PDF (útil para "Guardar como PDF").
     */
    Q_INVOKABLE bool printToPdf(QObject *doc, const QString &outputFile, int rotation = 0);

private:
    bool renderToPrinter(QPdfDocument *doc, class QPrinter &printer, int rotation);
};

#endif // PRINTMANAGER_H
