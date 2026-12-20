#include "brandheader.hpp"

#include <QLinearGradient>
#include <QPainter>
#include <algorithm>

namespace vocom {

BrandHeader::BrandHeader(QWidget *parent)
    : QWidget(parent),
      cube_(QStringLiteral(":/vocom/brand-cube.svg")),
      wordmark_(QStringLiteral(":/vocom/brand-wordmark.svg")),
      ribbon_(QStringLiteral(":/vocom/vocom-ribbon.png")) {
    setObjectName(QStringLiteral("brandHeader"));
    setAccessibleName(QStringLiteral("iruixos Vocom"));
    setSizePolicy(QSizePolicy::Expanding, QSizePolicy::Fixed);
    fitWindowHeight(760);
}

void BrandHeader::fitWindowHeight(int height) {
    setFixedHeight(std::clamp(qRound(88 + (height - 660) * .28), 88, 162));
}

void BrandHeader::paintEvent(QPaintEvent *) {
    QPainter p(this);
    p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
    constexpr int ruleHeight = 3;
    const qreal w = width(), h = height() - ruleHeight;
    QLinearGradient background(0, h, w, 0);
    background.setColorAt(0, QColor("#060d22"));
    background.setColorAt(.62, QColor("#0c2047"));
    background.setColorAt(1, QColor("#072b38"));
    p.fillRect(rect(), background);

    // Center the celestial rings on the right-aligned 3:2 ribbon.
    const QPointF center(w - .75 * h, h / 2);
    p.setPen(QPen(QColor(255, 212, 121, 95), .8));
    p.drawEllipse(center, .47 * h, .47 * h);
    p.setPen(QPen(QColor(94, 242, 218, 90), 1, Qt::DotLine));
    p.drawEllipse(center, .43 * h, .43 * h);

    constexpr int lockupWidth = 185;
    ribbon_.paint(&p, QRect(lockupWidth, 0, width() - lockupWidth, height() - ruleHeight),
                  Qt::AlignRight | Qt::AlignVCenter);

    const qreal scale = std::min(1., h / 128.);
    constexpr qreal left = 25;
    QFont title;
    title.setFamilies({"EB Garamond", "Palatino Linotype", "Noto Serif", "Liberation Serif"});
    title.setStyleHint(QFont::Serif);
    title.setPixelSize(qRound(40 * scale));
    p.setFont(title);
    const int lineHeight = p.fontMetrics().height();
    const qreal top = (h - 38 * scale - lineHeight) / 2;
    cube_.render(&p, QRectF(left, top, 38 * scale, 38 * scale));
    wordmark_.render(&p, QRectF(left + 44 * scale, top + 3 * scale, 100 * scale, 29 * scale));
    p.setPen(QColor("#fff2da"));
    p.drawText(QRectF(left, top + 38 * scale, w - left, lineHeight),
               Qt::AlignLeft | Qt::AlignVCenter, QStringLiteral("Vocom"));

    QLinearGradient rule(0, 0, w, 0);
    rule.setColorAt(0, QColor("#5b82ff"));
    rule.setColorAt(.5, QColor("#2fb8e0"));
    rule.setColorAt(1, QColor("#5ef2da"));
    p.fillRect(QRectF(0, h, w, ruleHeight), rule);
}

}
