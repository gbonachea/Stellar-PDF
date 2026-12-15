#include "AnnotationManager.h"

#include <poppler-annotation.h>
#include <poppler-converter.h>
#include <poppler-qt6.h>
#include <QFile>
#include <QFileInfo>
#include <QSaveFile>
#include <QTemporaryFile>
#include <QFont>
#include <QFontDatabase>
#include <QtMath>

AnnotationManager::AnnotationManager(QObject *parent) : QObject(parent) {}
QVariantList AnnotationManager::currentAnnotations() const
{
    QVariantList result;
    for (int i = 0; i < m_index; ++i) {
        const QVariantMap operation = m_history.at(i).toMap();
        if (operation.value("action").toString() == QLatin1String("add")) {
            result.append(operation.value("item"));
        } else {
            const QVariantList ids = operation.value("ids").toList();
            for (int j = result.size() - 1; j >= 0; --j)
                if (ids.contains(result.at(j).toMap().value("id")))
                    result.removeAt(j);
        }
    }
    return result;
}
QVariantList AnnotationManager::annotations() const { return m_original + currentAnnotations(); }
QStringList AnnotationManager::fontFamilies() const { return QFontDatabase::families(); }
bool AnnotationManager::canUndo() const { return m_index > 0; }
bool AnnotationManager::canRedo() const { return m_index < m_history.size(); }
bool AnnotationManager::dirty() const { return m_index != m_cleanIndex; }

void AnnotationManager::add(const QVariantMap &annotation)
{
    QVariantMap item = annotation;
    item.insert("id", ++m_nextId);
    item.insert("erasable", true);
    pushOperation({{"action", "add"}, {"item", item}});
}

void AnnotationManager::pushOperation(const QVariantMap &operation)
{
    if (m_cleanIndex > m_index)
        m_cleanIndex = -1;
    while (m_history.size() > m_index)
        m_history.removeLast();
    m_history.append(operation);
    ++m_index;
    emit changed();
}

void AnnotationManager::addInk(int page, const QVariantList &points)
{
    if (page < 0 || points.size() < 2)
        return;
    add({{"type", "ink"}, {"page", page}, {"points", points},
         {"color", m_color.name()}, {"penWidth", qBound(1, m_width, 40)},
         {"opacity", m_tool == 1 ? 0.35 : 1.0}});
}

void AnnotationManager::addText(int page, double x, double y, const QString &text)
{
    if (page < 0 || text.trimmed().isEmpty())
        return;
    add({{"type", "text"}, {"page", page}, {"x", qBound(0.0, x, 1.0)},
         {"y", qBound(0.0, y, 1.0)}, {"text", text}, {"color", m_color.name()},
         {"fontFamily", m_fontFamily}, {"fontSize", qBound(6, m_fontSize, 72)}});
}

void AnnotationManager::eraseInks(const QVariantList &ids)
{
    QVariantList valid;
    for (const QVariant &entry : currentAnnotations()) {
        const QVariantMap mark = entry.toMap();
        if (mark.value("type") == QLatin1String("ink") && ids.contains(mark.value("id")))
            valid.append(mark.value("id"));
    }
    if (!valid.isEmpty())
        pushOperation({{"action", "erase"}, {"ids", valid}});
}
void AnnotationManager::undo() { if (canUndo()) { --m_index; emit changed(); } }
void AnnotationManager::redo() { if (canRedo()) { ++m_index; emit changed(); } }
void AnnotationManager::clear() { m_original.clear(); m_history.clear(); m_index = 0; m_cleanIndex = 0; emit changed(); }
void AnnotationManager::markClean() { m_cleanIndex = m_index; emit changed(); }

void AnnotationManager::loadOriginal(const QString &source, const QString &password)
{
    m_original.clear();
    auto doc = Poppler::Document::load(source, password.toUtf8(), password.toUtf8());
    if (!doc || doc->isLocked()) {
        emit changed();
        return;
    }
    for (int i = 0; i < doc->numPages(); ++i) {
        auto page = doc->page(i);
        if (!page)
            continue;
        const auto existing = page->annotations();
        for (const auto &annotation : existing) {
            if (annotation->flags().testFlag(Poppler::Annotation::Hidden))
                continue;
            if (auto *ink = dynamic_cast<Poppler::InkAnnotation *>(annotation.get())) {
                for (const auto &path : ink->inkPaths()) {
                    QVariantList points;
                    for (const auto &point : path)
                        points.append(QVariantMap{{"x", point.x()}, {"y", point.y()}});
                    m_original.append(QVariantMap{{"type", "ink"}, {"page", i}, {"points", points},
                        {"color", ink->style().color().name()}, {"penWidth", ink->style().width()},
                        {"opacity", ink->style().opacity()}});
                }
            } else if (auto *text = dynamic_cast<Poppler::TextAnnotation *>(annotation.get())) {
                if (text->textType() == Poppler::TextAnnotation::InPlace) {
                    const QRectF rect = text->boundary();
                    m_original.append(QVariantMap{{"type", "text"}, {"page", i},
                        {"x", rect.x()}, {"y", rect.y()}, {"boxWidth", rect.width()},
                        {"boxHeight", rect.height()}, {"color", text->textColor().name()},
                        {"fontSize", text->textFont().pointSizeF() > 0 ? text->textFont().pointSizeF() : 12.0},
                        {"fontFamily", text->textFont().family()},
                        {"text", text->contents()}});
                }
            }
        }
    }
    emit changed();
}

bool AnnotationManager::save(const QString &source, const QString &password, const QString &destination, QString *error)
{
    auto fail = [error](const QString &message) { *error = message; return false; };
    if (QFileInfo(source).canonicalFilePath() == QFileInfo(destination).canonicalFilePath()
        && QFileInfo(destination).exists())
        return fail(tr("Elija un archivo distinto del PDF original."));
    auto doc = Poppler::Document::load(source, password.toUtf8(), password.toUtf8());
    if (!doc || doc->isLocked())
        return fail(tr("No se pudo abrir el PDF para guardar las anotaciones."));
    if (!doc->okToAddNotes())
        return fail(tr("El PDF no permite añadir anotaciones con la contraseña proporcionada."));

    for (const QVariant &entry : currentAnnotations()) {
        const QVariantMap mark = entry.toMap();
        auto page = doc->page(mark.value("page").toInt());
        if (!page)
            return fail(tr("No se pudo acceder a una página del PDF."));
        if (mark.value("type").toString() == QLatin1String("ink")) {
            QVector<QPointF> path;
            QRectF bounds;
            for (const QVariant &point : mark.value("points").toList()) {
                const QVariantMap p = point.toMap();
                QPointF pos(qBound(0.0, p.value("x").toDouble(), 1.0),
                            qBound(0.0, p.value("y").toDouble(), 1.0));
                path.append(pos);
                bounds = bounds.isNull() ? QRectF(pos, QSizeF(0.00001, 0.00001))
                                         : bounds.united(QRectF(pos, QSizeF(0.00001, 0.00001)));
            }
            if (path.size() < 2)
                continue;
            Poppler::InkAnnotation ink;
            ink.setBoundary(bounds.adjusted(-0.005, -0.005, 0.005, 0.005).intersected(QRectF(0, 0, 1, 1)));
            ink.setInkPaths({path});
            auto style = ink.style();
            style.setColor(QColor(mark.value("color", "#e53935").toString()));
            style.setWidth(mark.value("penWidth", 2).toDouble());
            style.setOpacity(mark.value("opacity", 1.0).toDouble());
            ink.setStyle(style);
            ink.setFlags({});
            page->addAnnotation(&ink);
        } else if (mark.value("type").toString() == QLatin1String("text")) {
            Poppler::TextAnnotation text(Poppler::TextAnnotation::InPlace);
            const double x = mark.value("x").toDouble();
            const double y = mark.value("y").toDouble();
            text.setBoundary(QRectF(qMin(x, 0.7), qMin(y, 0.9), 0.3, 0.1));
            text.setContents(mark.value("text").toString());
            text.setTextColor(QColor(mark.value("color", "#e53935").toString()));
            QFont font;
            font.setFamily(mark.value("fontFamily", "Sans Serif").toString());
            font.setPointSize(qBound(6, mark.value("fontSize", 12).toInt(), 72));
            text.setTextFont(font);
            text.setFlags({});
            page->addAnnotation(&text);
        }
    }

    QTemporaryFile temp(QFileInfo(destination).absolutePath() + "/.stellar-XXXXXX.pdf");
    if (!temp.open())
        return fail(tr("No se pudo crear un archivo temporal para guardar el PDF."));
    const QString tempName = temp.fileName();
    temp.close();
    auto converter = doc->pdfConverter();
    converter->setOutputFileName(tempName);
    converter->setPDFOptions(Poppler::PDFConverter::WithChanges);
    if (!converter->convert())
        return fail(tr("Poppler no pudo guardar el PDF con las anotaciones."));
    QFile input(tempName);
    QSaveFile output(destination);
    if (!input.open(QIODevice::ReadOnly) || !output.open(QIODevice::WriteOnly))
        return fail(tr("No se pudo escribir el archivo de destino."));
    while (!input.atEnd()) {
        const QByteArray chunk = input.read(1024 * 1024);
        if (chunk.isEmpty() && input.error() != QFile::NoError)
            return fail(tr("Error al leer el PDF generado."));
        if (output.write(chunk) != chunk.size())
            return fail(tr("Error al escribir el PDF de destino."));
    }
    if (!output.commit())
        return fail(tr("No se pudo completar el guardado del PDF."));
    m_cleanIndex = m_index;
    emit changed();
    return true;
}
