#pragma once

#include <QDebug>
#include <QIcon>
#include <QPixmap>
#include <QQuickImageProvider>

namespace Mux {

/// image://icon/<theme-icon-name>  or  image://icon//absolute/path.png
class IconProvider : public QQuickImageProvider
{
public:
    IconProvider() : QQuickImageProvider(QQuickImageProvider::Pixmap) {}

    QPixmap requestPixmap(const QString &id, QSize *size, const QSize &requestedSize) override
    {
        const int s = requestedSize.width() > 0 ? requestedSize.width() : 64;
        QIcon icon = id.startsWith(QLatin1Char('/')) ? QIcon(id) : QIcon::fromTheme(id);
        if (icon.isNull())
            icon = QIcon::fromTheme(QStringLiteral("application-x-executable"));
        QPixmap pm = icon.pixmap(QSize(s, s));
        if (pm.isNull())
            qWarning() << "IconProvider: no pixmap for" << id << "theme" << QIcon::themeName() << "fallback" << QIcon::fallbackThemeName()
                       << "paths" << QIcon::themeSearchPaths() << "hasThemeIcon" << QIcon::hasThemeIcon(id) << "sizes" << icon.availableSizes();
        if (size)
            *size = pm.size();
        return pm;
    }
};

} // namespace Mux
