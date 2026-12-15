#ifndef SETTINGSMANAGER_H
#define SETTINGSMANAGER_H

#include <QObject>
#include <QSettings>
#include <QStringList>

/**
 * @brief Persistencia de las preferencias básicas de Stellar PDF.
 *
 * Toda la configuración se guarda con QSettings en el archivo que Qt
 * determine para la organización "StellarPDF".
 */
class SettingsManager : public QObject
{
    Q_OBJECT

    Q_PROPERTY(bool sidebarVisible READ sidebarVisible WRITE setSidebarVisible NOTIFY sidebarVisibleChanged)
    Q_PROPERTY(int zoomMode READ zoomMode WRITE setZoomMode NOTIFY zoomModeChanged)
    Q_PROPERTY(double customZoom READ customZoom WRITE setCustomZoom NOTIFY customZoomChanged)
    Q_PROPERTY(int rotation READ rotation WRITE setRotation NOTIFY rotationChanged)
    Q_PROPERTY(QStringList recentFiles READ recentFiles NOTIFY recentFilesChanged)
    Q_PROPERTY(int windowX READ windowX WRITE setWindowX NOTIFY windowGeometryChanged)
    Q_PROPERTY(int windowY READ windowY WRITE setWindowY NOTIFY windowGeometryChanged)
    Q_PROPERTY(int windowWidth READ windowWidth WRITE setWindowWidth NOTIFY windowGeometryChanged)
    Q_PROPERTY(int windowHeight READ windowHeight WRITE setWindowHeight NOTIFY windowGeometryChanged)
    Q_PROPERTY(bool windowMaximized READ windowMaximized WRITE setWindowMaximized NOTIFY windowGeometryChanged)

public:
    // Modos de zoom: 0 = personalizado, 1 = ajustar al ancho, 2 = ajustar a página.
    enum class ZoomMode : int { Custom = 0, FitWidth = 1, FitPage = 2 };
    Q_ENUM(ZoomMode)

    explicit SettingsManager(QObject *parent = nullptr);
    ~SettingsManager() override = default;

    bool sidebarVisible() const;
    int zoomMode() const;
    double customZoom() const;
    int rotation() const;
    QStringList recentFiles() const;
    int windowX() const;
    int windowY() const;
    int windowWidth() const;
    int windowHeight() const;
    bool windowMaximized() const;

public slots:
    void setSidebarVisible(bool visible);
    void setZoomMode(int mode);
    void setCustomZoom(double zoom);
    void setRotation(int rotation);
    void setWindowX(int x);
    void setWindowY(int y);
    void setWindowWidth(int width);
    void setWindowHeight(int height);
    void setWindowMaximized(bool maximized);

    void addRecentFile(const QString &path);
    Q_INVOKABLE void clearRecentFiles();

signals:
    void sidebarVisibleChanged();
    void zoomModeChanged();
    void customZoomChanged();
    void rotationChanged();
    void recentFilesChanged();
    void windowGeometryChanged();

private:
    QSettings m_settings;
    bool m_sidebarVisible = true;
    int m_zoomMode = static_cast<int>(ZoomMode::FitPage);
    double m_customZoom = 100.0;
    int m_rotation = 0;
    QStringList m_recentFiles;
    int m_windowX = -1;
    int m_windowY = -1;
    int m_windowWidth = 1280;
    int m_windowHeight = 800;
    bool m_windowMaximized = false;
};

#endif // SETTINGSMANAGER_H
