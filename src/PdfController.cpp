#include "PdfController.h"

#include "PrintManager.h"
#include "SettingsManager.h"
#include "AnnotationManager.h"
#include "PdfTextUtils.h"

#include <QDir>
#include <QFile>
#include <QFileDialog>
#include <QFileInfo>
#include <QGuiApplication>
#include <QClipboard>
#include <QLocale>
#include <QMessageBox>
#include <QSaveFile>
#include <QQmlEngine>
#include <QStandardPaths>

#include <utility>

PdfController::PdfController(SettingsManager *settings,
                             PrintManager *printManager,
                             AnnotationManager *annotations,
                             QObject *parent)
    : QObject(parent)
    , m_settings(settings)
    , m_printManager(printManager)
    , m_annotations(annotations)
{
}

QUrl PdfController::documentUrl() const { return m_documentUrl; }
QString PdfController::documentName() const { return m_documentName; }
QString PdfController::errorMessage() const { return m_errorMessage; }
bool PdfController::documentOpen() const { return !m_documentUrl.isEmpty(); }
bool PdfController::passwordRequired() const { return m_passwordRequired; }
QString PdfController::password() const { return m_password; }
QStringList PdfController::recentFiles() const
{
    return m_settings ? m_settings->recentFiles() : QStringList();
}
QString PdfController::appVersion() const { return QStringLiteral("1.0.0"); }
QString PdfController::documentFileSize() const
{
    const QFileInfo file(m_documentUrl.toLocalFile());
    return file.exists() ? QLocale().formattedDataSize(file.size()) : QString();
}
QString PdfController::documentFilePath() const { return m_documentUrl.toLocalFile(); }
QVariantMap PdfController::wordAt(int page, double x, double y) const
{
    return PdfTextUtils::wordAt(m_document, page, QPointF(x, y));
}
void PdfController::copyText(const QString &text) const
{
    if (!text.isEmpty())
        QGuiApplication::clipboard()->setText(text);
}

void PdfController::setDocumentUrl(const QUrl &url)
{
    if (m_documentUrl == url)
        return;
    m_documentUrl = url;
    emit documentUrlChanged();
}

void PdfController::setDocumentName(const QString &name)
{
    if (m_documentName == name)
        return;
    m_documentName = name;
    emit documentNameChanged();
}

void PdfController::setErrorMessage(const QString &message)
{
    if (m_errorMessage == message)
        return;
    m_errorMessage = message;
    emit errorMessageChanged();
}

void PdfController::setPasswordRequired(bool required)
{
    if (m_passwordRequired == required)
        return;
    m_passwordRequired = required;
    emit passwordRequiredChanged();
    if (required)
        emit passwordRequested();
}

void PdfController::openFile(const QString &filePath)
{
    if (filePath.trimmed().isEmpty())
        return;

    const QFileInfo info(filePath);
    if (!info.exists() || !info.isFile()) {
        setErrorMessage(tr("No se encontró el archivo: %1").arg(filePath));
        return;
    }
    if (info.suffix().compare(QStringLiteral("pdf"), Qt::CaseInsensitive) != 0) {
        setErrorMessage(tr("El archivo no parece ser un PDF: %1").arg(info.fileName()));
        return;
    }

    const QString canonical = info.canonicalFilePath();
    const QUrl newUrl = QUrl::fromLocalFile(canonical);
    if (!confirmDiscard())
        return;
    m_annotations->clear();

    setErrorMessage(QString());
    setPasswordRequired(false);
    setPassword(QString());

    if (m_documentUrl == newUrl) {
        // Forzar recarga cuando se vuelve a abrir el mismo archivo.
        setDocumentUrl(QUrl());
        setDocumentUrl(newUrl);
    } else {
        setDocumentUrl(newUrl);
    }

    setDocumentName(info.fileName());
    if (m_settings)
        m_settings->addRecentFile(canonical);
    emit recentFilesChanged();
}

void PdfController::openUrl(const QUrl &url)
{
    if (!url.isValid())
        return;
    if (url.isLocalFile()) {
        openFile(url.toLocalFile());
    } else {
        setErrorMessage(tr("Stellar PDF solo abre archivos PDF locales."));
    }
}

void PdfController::openDialog()
{
    const QString startDir = m_settings && !m_settings->recentFiles().isEmpty()
                                 ? QFileInfo(m_settings->recentFiles().first()).absolutePath()
                                 : QDir::homePath();
    const QString path = QFileDialog::getOpenFileName(
        nullptr,
        tr("Abrir documento PDF"),
        startDir,
        tr("Documentos PDF (*.pdf);;Todos los archivos (*)"),
        nullptr, QFileDialog::DontUseNativeDialog);

    if (!path.isEmpty())
        openFile(path);
}

void PdfController::saveCopy()
{
    if (!documentOpen()) {
        setErrorMessage(tr("No hay ningún documento abierto."));
        return;
    }

    const QString source = m_documentUrl.toLocalFile();
    const QString destination = QFileDialog::getSaveFileName(
        nullptr,
        tr("Guardar copia del PDF"),
        QDir::homePath() + QDir::separator() + QFileInfo(source).fileName(),
        tr("Documentos PDF (*.pdf)"),
        nullptr, QFileDialog::DontUseNativeDialog);

    if (destination.isEmpty())
        return;
    if (QFileInfo(source).canonicalFilePath() == QFileInfo(destination).canonicalFilePath()
        && QFileInfo(destination).exists()) {
        setErrorMessage(tr("Elija un archivo distinto del PDF original."));
        return;
    }
    if (m_annotations->canUndo()) {
        QString error;
        if (!m_annotations->save(source, m_password, destination, &error)) {
            setErrorMessage(error);
            return;
        }
    } else {
        QFile input(source);
        QSaveFile output(destination);
        if (!input.open(QIODevice::ReadOnly) || !output.open(QIODevice::WriteOnly)) {
            setErrorMessage(tr("No se pudo guardar la copia en: %1").arg(destination));
            return;
        }
        while (!input.atEnd()) {
            const QByteArray data = input.read(1024 * 1024);
            if ((data.isEmpty() && input.error() != QFile::NoError) || output.write(data) != data.size()) {
                setErrorMessage(tr("Error al copiar el PDF."));
                return;
            }
        }
        if (!output.commit()) {
            setErrorMessage(tr("No se pudo completar el guardado."));
            return;
        }
        m_annotations->markClean();
    }
    setErrorMessage(QString());
}

void PdfController::printDocument(int rotation)
{
    if (m_annotations && m_annotations->canUndo()) {
        setErrorMessage(tr("Para imprimir las anotaciones, guarde una copia y use un visor PDF compatible."));
        return;
    }
    if (!m_document || !m_printManager) {
        setErrorMessage(tr("No hay ningún documento listo para imprimir."));
        return;
    }
    if (!m_printManager->printDocument(m_document.data(), rotation))
        setErrorMessage(tr("No se pudo completar la impresión."));
}

void PdfController::closeDocument()
{
    if (!confirmDiscard())
        return;
    m_annotations->clear();
    setDocumentUrl(QUrl());
    setDocumentName(QString());
    setPassword(QString());
    setPasswordRequired(false);
    setErrorMessage(QString());
}

bool PdfController::confirmDiscard()
{
    if (!m_annotations || !m_annotations->dirty())
        return true;
    return QMessageBox::warning(nullptr, tr("Anotaciones sin guardar"),
                                tr("Hay anotaciones sin guardar. ¿Desea descartarlas?"),
                                QMessageBox::Discard | QMessageBox::Cancel,
                                QMessageBox::Cancel) == QMessageBox::Discard;
}

void PdfController::registerDocument(QObject *document)
{
    auto *pdfDoc = qobject_cast<QPdfDocument *>(document);
    if (!pdfDoc && document)
        pdfDoc = qobject_cast<QPdfDocument *>(qmlExtendedObject(document));
    if (!pdfDoc || m_document.data() == pdfDoc)
        return;

    if (m_document)
        disconnect(m_document.data(), nullptr, this, nullptr);
    m_document = pdfDoc;

    connect(pdfDoc, &QPdfDocument::passwordRequired, this, [this]() {
        setPasswordRequired(true);
    });

    connect(pdfDoc, &QPdfDocument::statusChanged, this, [this](QPdfDocument::Status status) {
        if (status == QPdfDocument::Status::Ready) {
            m_annotations->loadOriginal(m_documentUrl.toLocalFile(), m_password);
            setPasswordRequired(false);
            setErrorMessage(QString());
        } else if (status == QPdfDocument::Status::Error && m_document) {
            setErrorMessage(describeError(m_document->error()));
        }
    });
}

void PdfController::setPassword(const QString &password)
{
    if (m_password == password)
        return;
    m_password = password;
    emit passwordChanged();
}

void PdfController::clearError()
{
    setErrorMessage(QString());
}

QString PdfController::describeError(QPdfDocument::Error error)
{
    switch (error) {
    case QPdfDocument::Error::FileNotFound:
        return tr("No se encontró el archivo PDF.");
    case QPdfDocument::Error::InvalidFileFormat:
        return tr("El archivo está dañado o no es un PDF válido.");
    case QPdfDocument::Error::IncorrectPassword:
        return tr("Contraseña incorrecta.");
    case QPdfDocument::Error::UnsupportedSecurityScheme:
        return tr("El esquema de seguridad de este PDF no es compatible.");
    case QPdfDocument::Error::DataNotYetAvailable:
        return tr("El documento todavía se está cargando.");
    case QPdfDocument::Error::Unknown:
    case QPdfDocument::Error::None:
    default:
        return tr("No se pudo leer el documento PDF.");
    }
}
