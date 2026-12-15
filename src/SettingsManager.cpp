#include "SettingsManager.h"

#include <algorithm>

SettingsManager::SettingsManager(QObject *parent)
    : QObject(parent)
{
    m_settings.beginGroup(QStringLiteral("General"));
    m_sidebarVisible = m_settings.value(QStringLiteral("sidebarVisible"), true).toBool();
    m_zoomMode = m_settings.value(QStringLiteral("zoomMode"), static_cast<int>(ZoomMode::FitPage)).toInt();
    m_customZoom = m_settings.value(QStringLiteral("customZoom"), 100.0).toDouble();
    m_rotation = m_settings.value(QStringLiteral("rotation"), 0).toInt();
    m_recentFiles = m_settings.value(QStringLiteral("recentFiles")).toStringList();
    m_settings.endGroup();

    m_settings.beginGroup(QStringLiteral("Window"));
    m_windowX = m_settings.value(QStringLiteral("x"), -1).toInt();
    m_windowY = m_settings.value(QStringLiteral("y"), -1).toInt();
    m_windowWidth = m_settings.value(QStringLiteral("width"), 1280).toInt();
    m_windowHeight = m_settings.value(QStringLiteral("height"), 800).toInt();
    m_windowMaximized = m_settings.value(QStringLiteral("maximized"), false).toBool();
    m_settings.endGroup();

    if (m_zoomMode < 0 || m_zoomMode > 2)
        m_zoomMode = static_cast<int>(ZoomMode::FitPage);
    if (m_customZoom < 10.0 || m_customZoom > 1000.0)
        m_customZoom = 100.0;
    if (m_rotation < 0 || m_rotation > 270 || m_rotation % 90 != 0)
        m_rotation = 0;

    m_recentFiles.removeDuplicates();
    while (m_recentFiles.size() > 7)
        m_recentFiles.removeLast();
}

bool SettingsManager::sidebarVisible() const { return m_sidebarVisible; }
int SettingsManager::zoomMode() const { return m_zoomMode; }
double SettingsManager::customZoom() const { return m_customZoom; }
int SettingsManager::rotation() const { return m_rotation; }
QStringList SettingsManager::recentFiles() const { return m_recentFiles; }
int SettingsManager::windowX() const { return m_windowX; }
int SettingsManager::windowY() const { return m_windowY; }
int SettingsManager::windowWidth() const { return m_windowWidth; }
int SettingsManager::windowHeight() const { return m_windowHeight; }
bool SettingsManager::windowMaximized() const { return m_windowMaximized; }

void SettingsManager::setSidebarVisible(bool visible)
{
    if (m_sidebarVisible == visible)
        return;
    m_sidebarVisible = visible;
    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("sidebarVisible"), visible);
    m_settings.endGroup();
    emit sidebarVisibleChanged();
}

void SettingsManager::setZoomMode(int mode)
{
    const int normalized = (mode >= 0 && mode <= 2) ? mode : static_cast<int>(ZoomMode::Custom);
    if (m_zoomMode == normalized)
        return;
    m_zoomMode = normalized;
    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("zoomMode"), normalized);
    m_settings.endGroup();
    emit zoomModeChanged();
}

void SettingsManager::setCustomZoom(double zoom)
{
    const double clamped = qBound(10.0, zoom, 1000.0);
    if (qFuzzyCompare(m_customZoom, clamped))
        return;
    m_customZoom = clamped;
    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("customZoom"), clamped);
    m_settings.endGroup();
    emit customZoomChanged();
}

void SettingsManager::setRotation(int rotation)
{
    int normalized = ((rotation % 360) + 360) % 360;
    normalized = (normalized / 90) * 90;
    if (m_rotation == normalized)
        return;
    m_rotation = normalized;
    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("rotation"), normalized);
    m_settings.endGroup();
    emit rotationChanged();
}

void SettingsManager::setWindowX(int x)
{
    if (m_windowX == x) return;
    m_windowX = x;
    m_settings.beginGroup(QStringLiteral("Window"));
    m_settings.setValue(QStringLiteral("x"), x);
    m_settings.endGroup();
    emit windowGeometryChanged();
}

void SettingsManager::setWindowY(int y)
{
    if (m_windowY == y) return;
    m_windowY = y;
    m_settings.beginGroup(QStringLiteral("Window"));
    m_settings.setValue(QStringLiteral("y"), y);
    m_settings.endGroup();
    emit windowGeometryChanged();
}

void SettingsManager::setWindowWidth(int width)
{
    if (width < 400 || m_windowWidth == width) return;
    m_windowWidth = width;
    m_settings.beginGroup(QStringLiteral("Window"));
    m_settings.setValue(QStringLiteral("width"), width);
    m_settings.endGroup();
    emit windowGeometryChanged();
}

void SettingsManager::setWindowHeight(int height)
{
    if (height < 300 || m_windowHeight == height) return;
    m_windowHeight = height;
    m_settings.beginGroup(QStringLiteral("Window"));
    m_settings.setValue(QStringLiteral("height"), height);
    m_settings.endGroup();
    emit windowGeometryChanged();
}

void SettingsManager::setWindowMaximized(bool maximized)
{
    if (m_windowMaximized == maximized) return;
    m_windowMaximized = maximized;
    m_settings.beginGroup(QStringLiteral("Window"));
    m_settings.setValue(QStringLiteral("maximized"), maximized);
    m_settings.endGroup();
    emit windowGeometryChanged();
}

void SettingsManager::addRecentFile(const QString &path)
{
    if (path.isEmpty())
        return;
    m_recentFiles.removeAll(path);
    m_recentFiles.prepend(path);
    while (m_recentFiles.size() > 7)
        m_recentFiles.removeLast();

    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("recentFiles"), m_recentFiles);
    m_settings.endGroup();
    emit recentFilesChanged();
}

void SettingsManager::clearRecentFiles()
{
    if (m_recentFiles.isEmpty())
        return;
    m_recentFiles.clear();
    m_settings.beginGroup(QStringLiteral("General"));
    m_settings.setValue(QStringLiteral("recentFiles"), m_recentFiles);
    m_settings.endGroup();
    emit recentFilesChanged();
}
