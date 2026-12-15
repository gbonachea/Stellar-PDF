#pragma once

#include <QObject>
#include <QVariantList>
#include <QColor>
#include <QStringList>

class AnnotationManager : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantList annotations READ annotations NOTIFY changed)
    Q_PROPERTY(bool canUndo READ canUndo NOTIFY changed)
    Q_PROPERTY(bool canRedo READ canRedo NOTIFY changed)
    Q_PROPERTY(bool dirty READ dirty NOTIFY changed)
    Q_PROPERTY(QColor drawingColor MEMBER m_color NOTIFY optionsChanged)
    Q_PROPERTY(int drawingWidth MEMBER m_width NOTIFY optionsChanged)
    Q_PROPERTY(int drawingTool MEMBER m_tool NOTIFY optionsChanged)
    Q_PROPERTY(QString fontFamily MEMBER m_fontFamily NOTIFY optionsChanged)
    Q_PROPERTY(int fontSize MEMBER m_fontSize NOTIFY optionsChanged)
    Q_PROPERTY(QStringList fontFamilies READ fontFamilies CONSTANT)
public:
    explicit AnnotationManager(QObject *parent = nullptr);
    QVariantList annotations() const;
    bool canUndo() const;
    bool canRedo() const;
    bool dirty() const;
    QStringList fontFamilies() const;
    Q_INVOKABLE void addInk(int page, const QVariantList &points);
    Q_INVOKABLE void addText(int page, double x, double y, const QString &text);
    Q_INVOKABLE void eraseInks(const QVariantList &ids);
    Q_INVOKABLE void undo();
    Q_INVOKABLE void redo();
    Q_INVOKABLE void clear();
    void loadOriginal(const QString &source, const QString &password);
    void markClean();
    bool save(const QString &source, const QString &password, const QString &destination, QString *error);
signals:
    void changed();
    void optionsChanged();
private:
    void add(const QVariantMap &annotation);
    void pushOperation(const QVariantMap &operation);
    QVariantList currentAnnotations() const;
    QVariantList m_history;
    QVariantList m_original;
    QColor m_color = QColor("#e53935");
    int m_width = 2;
    int m_tool = 0; // 0 pluma, 1 marcador, 2 borrador
    QString m_fontFamily = QStringLiteral("Sans Serif");
    int m_fontSize = 12;
    int m_nextId = 0;
    int m_index = 0;
    int m_cleanIndex = 0;
};
