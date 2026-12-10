#pragma once

#include <QColor>
#include <QFont>
#include <QPointer>
#include <QQuickPaintedItem>
#include <QSocketNotifier>
#include <deque>
#include <memory>
#include <vector>

struct VTerm;
struct VTermScreen;

/// A terminal emulator view: forkpty() + libvterm, painted with QPainter.
class TerminalItem : public QQuickPaintedItem
{
    Q_OBJECT
    Q_PROPERTY(QString fontFamily READ fontFamily WRITE setFontFamily NOTIFY fontChanged)
    Q_PROPERTY(int fontSize READ fontSize WRITE setFontSize NOTIFY fontChanged)
    Q_PROPERTY(QString title READ title NOTIFY titleChanged)
    Q_PROPERTY(QColor foreground READ foreground WRITE setForeground NOTIFY colorsChanged)
    Q_PROPERTY(QColor background READ background WRITE setBackground NOTIFY colorsChanged)
    Q_PROPERTY(QColor cursorColor READ cursorColor WRITE setCursorColor NOTIFY colorsChanged)
    Q_PROPERTY(QStringList command READ command WRITE setCommand)

public:
    explicit TerminalItem(QQuickItem *parent = nullptr);
    ~TerminalItem() override;

    void paint(QPainter *painter) override;

    QString fontFamily() const { return m_font.family(); }
    void setFontFamily(const QString &f);
    int fontSize() const { return m_font.pixelSize(); }
    void setFontSize(int px);
    QString title() const { return m_title; }
    QColor foreground() const { return m_fg; }
    void setForeground(const QColor &c);
    QColor background() const { return m_bg; }
    void setBackground(const QColor &c);
    QColor cursorColor() const { return m_cursor; }
    void setCursorColor(const QColor &c);
    QStringList command() const { return m_command; }
    void setCommand(const QStringList &c) { m_command = c; }

    Q_INVOKABLE void start();
    Q_INVOKABLE void copySelection();
    Q_INVOKABLE void paste();
    Q_INVOKABLE void zoom(int deltaPx);

signals:
    void fontChanged();
    void colorsChanged();
    void titleChanged();
    void finished(int exitCode);

protected:
    void keyPressEvent(QKeyEvent *e) override;
    void geometryChange(const QRectF &n, const QRectF &o) override;
    void wheelEvent(QWheelEvent *e) override;
    void mousePressEvent(QMouseEvent *e) override;
    void mouseMoveEvent(QMouseEvent *e) override;
    void mouseReleaseEvent(QMouseEvent *e) override;
    void focusInEvent(QFocusEvent *) override { update(); }
    void focusOutEvent(QFocusEvent *) override { update(); }

private:
    friend struct Callbacks;
    struct Cell { QString text; QColor fg, bg; bool bold = false, underline = false, reverse = false; };
    using Line = std::vector<Cell>;

    void updateMetrics();
    void resizeTerminal();
    void readPty();
    Cell cellAt(int row, int col) const;
    QColor toColor(const struct VTermColor &c, bool isFg) const;
    QPoint cellFromPos(const QPointF &p) const;
    QString selectedText() const;
    void applyPalette();

    VTerm *m_vt = nullptr;
    VTermScreen *m_screen = nullptr;
    int m_fd = -1;
    int m_pid = -1;
    std::unique_ptr<QSocketNotifier> m_notifier;

    QFont m_font;
    qreal m_cw = 8, m_ch = 16, m_ascent = 12;
    int m_rows = 24, m_cols = 80;
    QColor m_fg{0xcf, 0xe8, 0xee}, m_bg{0x05, 0x08, 0x0c}, m_cursor{0x00, 0xd9, 0xf5};
    QString m_title;
    QStringList m_command;

    std::deque<Line> m_scrollback;
    int m_scrollOffset = 0; // lines scrolled back
    int m_curRow = 0, m_curCol = 0;
    bool m_curVisible = true;

    QPoint m_selStart{-1, -1}, m_selEnd{-1, -1};
    bool m_selecting = false;
};
