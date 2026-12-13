#include "TerminalItem.h"

#include <QClipboard>
#include <QGuiApplication>
#include <QKeyEvent>
#include <QPainter>
#include <QFontMetricsF>
#include <QStandardPaths>

#include <pty.h>
#include <signal.h>
#include <sys/ioctl.h>
#include <sys/wait.h>
#include <unistd.h>
#include <vterm.h>

namespace {
constexpr size_t kMaxScrollback = 5000;
}

// libvterm callbacks (static, forwarded to the item)
struct Callbacks
{
    static int damage(VTermRect, void *u) { static_cast<TerminalItem *>(u)->update(); return 1; }
    static int moveCursor(VTermPos pos, VTermPos, int visible, void *u)
    {
        auto *t = static_cast<TerminalItem *>(u);
        t->m_curRow = pos.row; t->m_curCol = pos.col; t->m_curVisible = visible;
        t->update();
        return 1;
    }
    static int setProp(VTermProp prop, VTermValue *val, void *u)
    {
        auto *t = static_cast<TerminalItem *>(u);
        if (prop == VTERM_PROP_TITLE && val->string.initial) {
            // Title may arrive in fragments; keep it simple and take whole strings.
            t->m_title = QString::fromUtf8(val->string.str, int(val->string.len));
            emit t->titleChanged();
        } else if (prop == VTERM_PROP_CURSORVISIBLE) {
            t->m_curVisible = val->boolean;
            t->update();
        }
        return 1;
    }
    static int bell(void *) { return 1; }
    static int pushLine(int cols, const VTermScreenCell *cells, void *u)
    {
        auto *t = static_cast<TerminalItem *>(u);
        TerminalItem::Line line;
        line.reserve(size_t(cols));
        for (int i = 0; i < cols; ++i) {
            TerminalItem::Cell c;
            QString s;
            for (int k = 0; k < VTERM_MAX_CHARS_PER_CELL && cells[i].chars[k]; ++k)
                s += QString::fromUcs4(reinterpret_cast<const char32_t *>(&cells[i].chars[k]), 1);
            c.text = s;
            c.fg = t->toColor(cells[i].fg, true);
            c.bg = t->toColor(cells[i].bg, false);
            c.bold = cells[i].attrs.bold;
            c.underline = cells[i].attrs.underline;
            c.reverse = cells[i].attrs.reverse;
            line.push_back(c);
        }
        t->m_scrollback.push_back(std::move(line));
        if (t->m_scrollback.size() > kMaxScrollback)
            t->m_scrollback.pop_front();
        return 1;
    }
    static void output(const char *s, size_t len, void *u)
    {
        auto *t = static_cast<TerminalItem *>(u);
        if (t->m_fd >= 0)
            [[maybe_unused]] auto r = ::write(t->m_fd, s, len);
    }
};

static const VTermScreenCallbacks kScreenCbs = {
    Callbacks::damage, nullptr, Callbacks::moveCursor, Callbacks::setProp,
    Callbacks::bell, nullptr, Callbacks::pushLine, nullptr, nullptr,
};

TerminalItem::TerminalItem(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    setFlag(ItemHasContents, true);
    setFlag(ItemAcceptsInputMethod, true);
    setActiveFocusOnTab(true);
    setAcceptedMouseButtons(Qt::LeftButton | Qt::MiddleButton);
    m_font = QFont(QStringLiteral("JetBrains Mono"));
    m_font.setStyleHint(QFont::Monospace);
    m_font.setPixelSize(15);
    updateMetrics();

    m_vt = vterm_new(m_rows, m_cols);
    vterm_set_utf8(m_vt, 1);
    vterm_output_set_callback(m_vt, Callbacks::output, this);
    m_screen = vterm_obtain_screen(m_vt);
    vterm_screen_enable_altscreen(m_screen, 1);
    vterm_screen_set_callbacks(m_screen, &kScreenCbs, this);
    vterm_screen_reset(m_screen, 1);
    applyPalette();
}

TerminalItem::~TerminalItem()
{
    if (m_pid > 0) {
        ::kill(m_pid, SIGHUP);
        ::waitpid(m_pid, nullptr, WNOHANG);
    }
    if (m_fd >= 0)
        ::close(m_fd);
    vterm_free(m_vt);
}

void TerminalItem::applyPalette()
{
    VTermState *st = vterm_obtain_state(m_vt);
    auto set = [&](bool fg, const QColor &c) {
        VTermColor vc;
        vterm_color_rgb(&vc, uint8_t(c.red()), uint8_t(c.green()), uint8_t(c.blue()));
        if (fg) vterm_state_set_default_colors(st, &vc, nullptr);
    };
    VTermColor f, b;
    vterm_color_rgb(&f, uint8_t(m_fg.red()), uint8_t(m_fg.green()), uint8_t(m_fg.blue()));
    vterm_color_rgb(&b, uint8_t(m_bg.red()), uint8_t(m_bg.green()), uint8_t(m_bg.blue()));
    vterm_state_set_default_colors(st, &f, &b);
    Q_UNUSED(set);
    // MUX ANSI palette (instead of the default saturated blue/green): cyan family, soft red/green/yellow.
    static const char *ansi[16] = { "#000000", "#ff5370", "#00e676", "#ffd54f", "#3aa0ff", "#c77dff", "#00d9f5", "#cfe8ee",
                                    "#4a5a60", "#ff7a90", "#5dffa6", "#ffe082", "#7cc4ff", "#e0a8ff", "#5cf0ff", "#ffffff" };
    for (int i = 0; i < 16; ++i) {
        const QColor c(QLatin1String(ansi[i]));
        VTermColor vc;
        vterm_color_rgb(&vc, uint8_t(c.red()), uint8_t(c.green()), uint8_t(c.blue()));
        vterm_state_set_palette_color(st, i, &vc);
    }
}

void TerminalItem::updateMetrics()
{
    QFontMetricsF fm(m_font);
    m_cw = fm.horizontalAdvance(QLatin1Char('M'));
    m_ch = std::ceil(fm.height());
    m_ascent = fm.ascent();
}

void TerminalItem::setFontFamily(const QString &f) { m_font.setFamily(f); updateMetrics(); resizeTerminal(); emit fontChanged(); update(); }
void TerminalItem::setFontSize(int px) { m_font.setPixelSize(qBound(8, px, 48)); updateMetrics(); resizeTerminal(); emit fontChanged(); update(); }
void TerminalItem::zoom(int d) { setFontSize(fontSize() + d); }
void TerminalItem::setForeground(const QColor &c) { m_fg = c; applyPalette(); emit colorsChanged(); update(); }
void TerminalItem::setBackground(const QColor &c) { m_bg = c; applyPalette(); emit colorsChanged(); update(); }
void TerminalItem::setCursorColor(const QColor &c) { m_cursor = c; emit colorsChanged(); update(); }

void TerminalItem::start()
{
    if (m_fd >= 0)
        return;
    QStringList cmd = m_command;
    if (cmd.isEmpty()) {
        QString sh = qEnvironmentVariable("SHELL");
        cmd << (sh.isEmpty() ? QStringLiteral("/bin/bash") : sh);
    }
    // Build argv before fork: no allocation in the child.
    std::vector<QByteArray> store;
    for (const QString &s : cmd) store.push_back(s.toLocal8Bit());
    std::vector<char *> argv;
    for (auto &b : store) argv.push_back(b.data());
    argv.push_back(nullptr);

    struct winsize ws{};
    ws.ws_row = ushort(m_rows); ws.ws_col = ushort(m_cols);
    int fd = -1;
    pid_t pid = forkpty(&fd, nullptr, nullptr, &ws);
    if (pid < 0)
        return;
    if (pid == 0) {
        setenv("TERM", "xterm-256color", 1);
        setenv("COLORTERM", "truecolor", 1);
        execvp(argv[0], argv.data());
        _exit(127);
    }
    m_fd = fd;
    m_pid = pid;
    m_notifier = std::make_unique<QSocketNotifier>(m_fd, QSocketNotifier::Read);
    connect(m_notifier.get(), &QSocketNotifier::activated, this, &TerminalItem::readPty);
}

void TerminalItem::readPty()
{
    char buf[16384];
    ssize_t n = ::read(m_fd, buf, sizeof buf);
    if (n > 0) {
        vterm_input_write(m_vt, buf, size_t(n));
        vterm_screen_flush_damage(m_screen);
        update();
        return;
    }
    // EOF / error: child exited
    m_notifier.reset();
    ::close(m_fd);
    m_fd = -1;
    int status = 0;
    if (m_pid > 0)
        ::waitpid(m_pid, &status, 0);
    m_pid = -1;
    emit finished(WIFEXITED(status) ? WEXITSTATUS(status) : -1);
}

void TerminalItem::resizeTerminal()
{
    int cols = qMax(2, int(width() / m_cw));
    int rows = qMax(2, int(height() / m_ch));
    if (cols == m_cols && rows == m_rows)
        return;
    m_cols = cols; m_rows = rows;
    vterm_set_size(m_vt, rows, cols);
    if (m_fd >= 0) {
        struct winsize ws{};
        ws.ws_row = ushort(rows); ws.ws_col = ushort(cols);
        ::ioctl(m_fd, TIOCSWINSZ, &ws);
    }
    update();
}

void TerminalItem::geometryChange(const QRectF &n, const QRectF &o)
{
    QQuickPaintedItem::geometryChange(n, o);
    resizeTerminal();
}

QColor TerminalItem::toColor(const VTermColor &c, bool isFg) const
{
    if (VTERM_COLOR_IS_DEFAULT_FG(&c)) return m_fg;
    if (VTERM_COLOR_IS_DEFAULT_BG(&c)) return m_bg;
    VTermColor rgb = c;
    if (VTERM_COLOR_IS_INDEXED(&c))
        vterm_state_convert_color_to_rgb(vterm_obtain_state(m_vt), &rgb);
    Q_UNUSED(isFg);
    return QColor(rgb.rgb.red, rgb.rgb.green, rgb.rgb.blue);
}

TerminalItem::Cell TerminalItem::cellAt(int row, int col) const
{
    // row is in "view" coordinates, accounting for scrollback offset
    int sbRows = int(m_scrollback.size());
    int absRow = row - m_scrollOffset; // negative = in scrollback
    Cell out;
    if (absRow < 0) {
        int idx = sbRows + absRow;
        if (idx >= 0 && idx < sbRows) {
            const Line &l = m_scrollback[size_t(idx)];
            if (col < int(l.size())) return l[size_t(col)];
        }
        out.fg = m_fg; out.bg = m_bg;
        return out;
    }
    VTermScreenCell vc;
    VTermPos pos{absRow, col};
    if (!vterm_screen_get_cell(m_screen, pos, &vc)) { out.fg = m_fg; out.bg = m_bg; return out; }
    for (int k = 0; k < VTERM_MAX_CHARS_PER_CELL && vc.chars[k]; ++k)
        out.text += QString::fromUcs4(reinterpret_cast<const char32_t *>(&vc.chars[k]), 1);
    out.fg = toColor(vc.fg, true);
    out.bg = toColor(vc.bg, false);
    out.bold = vc.attrs.bold;
    out.underline = vc.attrs.underline;
    out.reverse = vc.attrs.reverse;
    return out;
}

void TerminalItem::paint(QPainter *p)
{
    p->fillRect(boundingRect(), m_bg);
    p->setRenderHint(QPainter::TextAntialiasing);
    QFont normal = m_font, bold = m_font;
    bold.setBold(true);

    auto selected = [&](int r, int c) {
        if (m_selStart.x() < 0) return false;
        QPoint a = m_selStart, b = m_selEnd;
        if (b.y() < a.y() || (b.y() == a.y() && b.x() < a.x())) std::swap(a, b);
        if (r < a.y() || r > b.y()) return false;
        if (r == a.y() && c < a.x()) return false;
        if (r == b.y() && c > b.x()) return false;
        return true;
    };

    for (int r = 0; r < m_rows; ++r) {
        for (int c = 0; c < m_cols; ++c) {
            Cell cell = cellAt(r, c);
            QColor fg = cell.fg, bg = cell.bg;
            if (cell.reverse) std::swap(fg, bg);
            if (selected(r, c)) { bg = QColor(0x00, 0x6f, 0x7e); fg = Qt::white; }
            QRectF rect(c * m_cw, r * m_ch, m_cw, m_ch);
            if (bg != m_bg)
                p->fillRect(rect, bg);
            if (!cell.text.isEmpty() && cell.text != QLatin1String(" ")) {
                p->setFont(cell.bold ? bold : normal);
                p->setPen(fg);
                p->drawText(QPointF(rect.x(), rect.y() + m_ascent), cell.text);
            }
            if (cell.underline) {
                p->setPen(fg);
                p->drawLine(QPointF(rect.left(), rect.bottom() - 1.5), QPointF(rect.right(), rect.bottom() - 1.5));
            }
        }
    }
    if (m_curVisible && m_scrollOffset == 0) {
        QRectF cr(m_curCol * m_cw, m_curRow * m_ch, m_cw, m_ch);
        if (hasActiveFocus()) {
            p->fillRect(cr, QColor(m_cursor.red(), m_cursor.green(), m_cursor.blue(), 170));
        } else {
            p->setPen(m_cursor);
            p->drawRect(cr.adjusted(0.5, 0.5, -0.5, -0.5));
        }
    }
}

void TerminalItem::keyPressEvent(QKeyEvent *e)
{
    if (m_fd < 0) { e->ignore(); return; }
    const auto mods = e->modifiers();
    // Application-level shortcuts
    if ((mods & Qt::ControlModifier) && (mods & Qt::ShiftModifier)) {
        if (e->key() == Qt::Key_C) { copySelection(); return; }
        if (e->key() == Qt::Key_V) { paste(); return; }
    }
    if ((mods & Qt::ControlModifier) && !(mods & Qt::ShiftModifier)) {
        if (e->key() == Qt::Key_Plus || e->key() == Qt::Key_Equal) { zoom(1); return; }
        if (e->key() == Qt::Key_Minus) { zoom(-1); return; }
    }

    VTermModifier vm = VTERM_MOD_NONE;
    if (mods & Qt::ShiftModifier) vm = VTermModifier(vm | VTERM_MOD_SHIFT);
    if (mods & Qt::AltModifier) vm = VTermModifier(vm | VTERM_MOD_ALT);
    if (mods & Qt::ControlModifier) vm = VTermModifier(vm | VTERM_MOD_CTRL);

    VTermKey key = VTERM_KEY_NONE;
    switch (e->key()) {
    case Qt::Key_Return: case Qt::Key_Enter: key = VTERM_KEY_ENTER; break;
    case Qt::Key_Tab: key = VTERM_KEY_TAB; break;
    case Qt::Key_Backtab: key = VTERM_KEY_TAB; vm = VTermModifier(vm | VTERM_MOD_SHIFT); break;
    case Qt::Key_Backspace: key = VTERM_KEY_BACKSPACE; break;
    case Qt::Key_Escape: key = VTERM_KEY_ESCAPE; break;
    case Qt::Key_Up: key = VTERM_KEY_UP; break;
    case Qt::Key_Down: key = VTERM_KEY_DOWN; break;
    case Qt::Key_Left: key = VTERM_KEY_LEFT; break;
    case Qt::Key_Right: key = VTERM_KEY_RIGHT; break;
    case Qt::Key_Insert: key = VTERM_KEY_INS; break;
    case Qt::Key_Delete: key = VTERM_KEY_DEL; break;
    case Qt::Key_Home: key = VTERM_KEY_HOME; break;
    case Qt::Key_End: key = VTERM_KEY_END; break;
    case Qt::Key_PageUp: key = VTERM_KEY_PAGEUP; break;
    case Qt::Key_PageDown: key = VTERM_KEY_PAGEDOWN; break;
    default:
        if (e->key() >= Qt::Key_F1 && e->key() <= Qt::Key_F12)
            key = VTermKey(VTERM_KEY_FUNCTION(e->key() - Qt::Key_F1 + 1));
        break;
    }
    m_scrollOffset = 0;
    if (key != VTERM_KEY_NONE) {
        vterm_keyboard_key(m_vt, key, vm);
    } else if (!e->text().isEmpty() && !e->text().at(0).isNull() && e->text().at(0).unicode() >= 0x20) {
        for (uint cp : e->text().toUcs4())
            vterm_keyboard_unichar(m_vt, cp, VTermModifier(vm & ~VTERM_MOD_SHIFT));
    } else if ((mods & Qt::ControlModifier) && e->key() >= Qt::Key_A && e->key() <= Qt::Key_Z) {
        vterm_keyboard_unichar(m_vt, uint('a' + (e->key() - Qt::Key_A)), VTERM_MOD_CTRL);
    } else {
        e->ignore();
        return;
    }
    update();
}

void TerminalItem::wheelEvent(QWheelEvent *e)
{
    int lines = e->angleDelta().y() / 40;
    m_scrollOffset = qBound(0, m_scrollOffset + lines, int(m_scrollback.size()));
    update();
}

QPoint TerminalItem::cellFromPos(const QPointF &p) const
{
    return { qBound(0, int(p.x() / m_cw), m_cols - 1), qBound(0, int(p.y() / m_ch), m_rows - 1) };
}

void TerminalItem::mousePressEvent(QMouseEvent *e)
{
    forceActiveFocus();
    if (e->button() == Qt::MiddleButton) { paste(); return; }
    m_selStart = m_selEnd = cellFromPos(e->position());
    m_selecting = true;
    update();
}

void TerminalItem::mouseMoveEvent(QMouseEvent *e)
{
    if (!m_selecting) return;
    m_selEnd = cellFromPos(e->position());
    update();
}

void TerminalItem::mouseReleaseEvent(QMouseEvent *)
{
    m_selecting = false;
    if (m_selStart == m_selEnd) { m_selStart = m_selEnd = QPoint(-1, -1); update(); }
}

QString TerminalItem::selectedText() const
{
    if (m_selStart.x() < 0) return {};
    QPoint a = m_selStart, b = m_selEnd;
    if (b.y() < a.y() || (b.y() == a.y() && b.x() < a.x())) std::swap(a, b);
    QString out;
    for (int r = a.y(); r <= b.y(); ++r) {
        int c0 = r == a.y() ? a.x() : 0;
        int c1 = r == b.y() ? b.x() : m_cols - 1;
        QString line;
        for (int c = c0; c <= c1; ++c) {
            QString t = cellAt(r, c).text;
            line += t.isEmpty() ? QStringLiteral(" ") : t;
        }
        while (line.endsWith(QLatin1Char(' '))) line.chop(1);
        out += line;
        if (r != b.y()) out += QLatin1Char('\n');
    }
    return out;
}

void TerminalItem::copySelection()
{
    const QString t = selectedText();
    if (!t.isEmpty())
        QGuiApplication::clipboard()->setText(t);
}

void TerminalItem::paste()
{
    const QString t = QGuiApplication::clipboard()->text();
    if (t.isEmpty() || m_fd < 0) return;
    vterm_keyboard_start_paste(m_vt);
    for (uint cp : t.toUcs4())
        vterm_keyboard_unichar(m_vt, cp == '\n' ? '\r' : cp, VTERM_MOD_NONE);
    vterm_keyboard_end_paste(m_vt);
}
