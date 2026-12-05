"""
يولّد صور الأشهر بالثلث جاهزة للكشيدة (gmkN / hmkN / gskN للشامية، بزخرفة وبلا زخرفة) وجدول مواضعها لـ Widgets/Kashida.swift،
وصورة «مضى على» (lbl_agoto_t) من صور الخط الأصلية نفسها.

نقطة القطع لكل شهر اختيرت بالعين عند مفصل الكشيدة الطبيعي (ينـاير، رمضـان، ديسـمبر…).
عند القطع تُدرج كشيدة قصيرة (K0 بكسل) من عمود الوصلة النظيف؛ وأي حركة أو زخرفة تعبر القطع تنتقل كاملة
مع حرفها. في التطبيق يُقصّ عمود الوسط ويُمدّ بقدر عرض رقم اليوم.
الاستخدام: python3 tools/calli/make_kashida.py   (يكتب في Resources/Calli ويطبع جدول Swift)
"""
import os
import sys
import numpy as np
from PIL import Image
from scipy import ndimage

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import kashida_lib as K  # noqa: E402

ROOT = os.path.abspath(os.path.join(HERE, '..', '..'))
CALLI = os.path.join(ROOT, 'Resources', 'Calli')
K.R = CALLI
K0 = 4


def layout_top(img):
    """أعلى ما يُحسب في التخطيط: جسم الحروف (المكوّنات الكبيرة)، والحركات الصغيرة فوقه ترتفع ٢٠ بكسل على الأكثر"""
    a = np.array(img)[..., 3] > 20
    ink = int(np.where(a.any(1))[0].min())
    lab, n = ndimage.label(a)
    sizes = ndimage.sum(a, lab, range(1, n + 1))
    big = np.isin(lab, [i + 1 for i, v in enumerate(sizes) if v > 900])
    body = int(np.where(big.any(1))[0].min())
    return min(body, ink + 20)


def make_agoto():
    for suf in ('', '_n'):
        lt = Image.open(os.path.join(CALLI, f'lbl_leftto_t{suf}.png')).convert('RGBA')
        ag = Image.open(os.path.join(CALLI, f'lbl_ago_t{suf}.png')).convert('RGBA')
        ala = lt.crop((0, 0, 228, lt.size[1]))        # «على» كما هي في «باقي على»
        gap = 241 - 228                                # نفس الفراغ بين الكلمتين في الأصل
        dy = 203 - 194                                 # محاذاة قاع «ى» في الكلمتين
        top = min(0, dy); bottom = max(ala.size[1], ag.size[1] + dy)
        W = ala.size[0] + gap + ag.size[0]; H = bottom - top
        out = Image.new('RGBA', (W, H), (0, 0, 0, 0))
        out.alpha_composite(ala, (0, -top))
        out.alpha_composite(ag, (ala.size[0] + gap, dy - top))
        a = np.array(out)[..., 3]; ys = np.where(a.any(1))[0]; xs = np.where(a.any(0))[0]
        pad = 4
        out = out.crop((max(0, xs.min() - pad), max(0, ys.min() - pad), min(W, xs.max() + 1 + pad), min(H, ys.max() + 1 + pad)))
        out.save(os.path.join(CALLI, f'lbl_agoto_t{suf}.png'), optimize=True)


def main():
    make_agoto()
    rows = []
    for name, cut in K.CUTS.items():
        kind, m = name[:2], name[2:]
        out_name = f'{kind}k{m}'
        # كشيدة أولية تتسع لما ينتقل من حركات/زخارف حول القطع، ويبقى في وسطها عمود نظيف يُمدّ في التطبيق
        _, _, _, _, _, lo, ro = K.stretch(name, 1, ornaments=True, info=True)
        k0 = max(K0, lo + ro + 6)
        col = cut + lo + 3
        for orn, suf in ((True, ''), (False, '_n')):
            im, cx, top, bot, moved = K.stretch(name, k0, ornaments=orn)
            im.save(os.path.join(CALLI, out_name + suf + '.png'), optimize=True)
            if orn:
                ref = im
        rows.append((out_name, cut, k0, col, top, bot, layout_top(ref), ref.size[0]))
    print('    static let table: [String: KJoint] = [')
    for n, c, k0, col, t, b, bt, w in rows:
        print(f'        "{n}": KJoint(start: {c}, base: {k0}, col: {col}, top: {t}, bottom: {b}, layTop: {bt}, width: {w}),')
    print('    ]')


if __name__ == '__main__':
    main()
