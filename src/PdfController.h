#ifndef PDFCONTROLLER_H
#define PDFCONTROLLER_H

#include <QObject>
#include <QPdfDocument>
#include <QPointer>
#include <QString>
#include <QUrl>
#include <QVariantMap>

class SettingsManager;
class PrintManager;
class AnnotationManager;

/**
 * @brief Controller principal: apertura, guardado, errores y estado del documento.
 *
 * La instancia QML `PdfDocument` expone QPdfDocument como objeto de extensión.
 * registerDocument() obtiene ese objeto para compartir el documento visible.
 */
class PdfController : public QObject
{
    Q_OBJECT

    Q_PROPERTY(QUrl documentUrl READ documentUrl NOTIFY documentUrlChanged)
    Q_PROPERTY(QString documentName READ documentName NOTIFY documentNameChanged)
    Q_PROPERTY(QString errorMessage READ errorMessage NOTIFY errorMessageChanged)
    Q_PROPERTY(bool documentOpen READ documentOpen NOTIFY documentUrlChanged)
    Q_PROPERTY(bool passwordRequired READ passwordRequired NOTIFY passwordRequiredChanged)
    Q_PROPERTY(QString password READ password WRITE setPassword NOTIFY passwordChanged)
    Q_PROPERTY(QStringList recentFiles READ recentFiles NOTIFY recentFilesChanged)
    Q_PROPERTY(QString appVersion READ appVersion CONSTANT)

public:
    explicit PdfController(SettingsManager *settings,
                           PrintManager *printManager,
                           AnnotationManager *annotations,
                           QObject *parent = nullptr);
    ~PdfController() override = default;

    QUrl documentUrl() const;
    QString documentName() const;
    QString errorMessage() const;
    bool documentOpen() const;
    bool passwordRequired() const;
    QString password() const;
    QStringList recentFiles() const;
    QString appVersion() const;
    Q_INVOKABLE QString documentFileSize() const;
    Q_INVOKABLE QString documentFilePath() const;
    Q_INVOKABLE QVariantMap wordAt(int page, double x, double y) const;
    Q_INVOKABLE void copyText(const QString &text) const;

public slots:
    /** Abre un archivo PDF validando ruta y formato. */
    void openFile(const QString &filePath);
    /** Versión de openFile() que acepta las QUrl que entrega un DropArea. */
    void openUrl(const QUrl &url);
    /** Muestra el diálogo nativo de apertura. */
    void openDialog();
    /** Guarda una copia del archivo PDF original. */
    void saveCopy();
    /** Imprime el documento registrado con el diálogo del sistema. */
    void printDocument(int rotation = 0);
    /** Cierra el documento actual. */
    void closeDocument();
    /** Registra la instancia PdfDocument creada en QML. */
    void registerDocument(QObject *document);
    /** Envía la contraseña introducida por el usuario. */
    void setPassword(const QString &password);
    /** Limpia el mensaje de error visible. */
    void clearError();
    bool confirmDiscard();

signals:
    void documentUrlChanged();
    void documentNameChanged();
    void errorMessageChanged();
    void passwordRequiredChanged();
    void passwordRequested();
    void passwordChanged();
    void recentFilesChanged();
    void openDialogRequested();

private:
    void setDocumentUrl(const QUrl &url);
    void setDocumentName(const QString &name);
    void setErrorMessage(const QString &message);
    void setPasswordRequired(bool required);
    static QString describeError(QPdfDocument::Error error);

    SettingsManager *m_settings = nullptr;
    PrintManager *m_printManager = nullptr;
    AnnotationManager *m_annotations = nullptr;
    QPointer<QPdfDocument> m_document;
    QUrl m_documentUrl;
    QString m_documentName;
    QString m_errorMessage;
    QString m_password;
    bool m_passwordRequired = false;
};

#endif // PDFCONTROLLER_H
