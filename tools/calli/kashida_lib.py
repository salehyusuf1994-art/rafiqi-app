"""كشيدة من صورة الخط الأصلية: تكرار عمود الوصلة النظيف، وأي حركة أو زخرفة تعبر القطع تنتقل كاملة مع حرفها"""
from PIL import Image
import numpy as np
from scipy import ndimage
R = '/home/claude/rafiqi-app/Resources/Calli'

# نقاط القطع المختارة بالعين (بكسل الصورة الأصلية) — مفاصل الكشيدة الطبيعية
CUTS = {
    'gm1': 156, 'gm2': 82, 'gm3': 301, 'gm4': 115, 'gm5': 179, 'gm6': 101, 'gm7': 101, 'gm8': 167,
    'gm9': 201, 'gm10': 167, 'gm11': 170, 'gm12': 176,
    'hm1': 197, 'hm2': 120, 'hm3': 71, 'hm4': 82, 'hm5': 554, 'hm6': 571, 'hm7': 131, 'hm8': 209,
    'hm9': 179, 'hm10': 202, 'hm11': 245, 'hm12': 81,
    # الأشهر الشامية (آذار وآب حروفهما منفصلة): كانـون بعد النون الأولى (نقطتها تنتقل معها)
    'gs1': 473, 'gs2': 148, 'gs4': 187, 'gs5': 145, 'gs6': 301, 'gs7': 166, 'gs9': 170,
    'gs10': 552, 'gs11': 530, 'gs12': 496,
}
# الحركة/الزخرفة العابرة للقطع تتبع الحرف الذي فوقه/تحته: يمين القطع (الحرف السابق في القراءة)
SIDE_DEFAULT = 'right'
# نقاط تتبع حرفها يمين القطع وإن كانت كلها يساره (نقطة النون في «كانـون» مزاحة يسار سنّها) — نقطة بكسل داخلها (x, y)
FORCE_RIGHT = {'gs1': [(465, 111)], 'gs12': [(489, 110)]}


def load(name):
    I = np.array(Image.open(f'{R}/{name}.png').convert('RGBA'))
    try:
        N = np.array(Image.open(f'{R}/{name}_n.png').convert('RGBA'))
    except FileNotFoundError:
        N = I
    return I, N


def stroke_column(N, xc):
    """عمود الوصلة: أقرب عمود سليم (بلا خط تقطيع خافت) حول القطع، مقصور على صفوف الوصلة"""
    best = None
    for dx in (0, 1, -1, 2, -2, 3, -3, 4, -4, 5, -5, 6, -6):
        x = xc + dx
        a = N[:, x, 3]
        band = a[188:226]
        if band.max() >= 250:
            best = x
            break
    a = N[:, best, 3].copy()
    ys = np.where(a[188:226] > 20)[0] + 188
    col = np.zeros_like(N[:, best:best + 1, :])
    col[ys.min():ys.max() + 1, 0, :] = N[ys.min():ys.max() + 1, best, :]
    return col, int(ys.min()), int(ys.max())


def stretch(name, L, ornaments=True, xc=None, info=False):
    I, N = load(name)
    src = I if ornaments else N
    xc = CUTS[name] if xc is None else xc
    H, W = src.shape[:2]
    col, top, bot = stroke_column(N, xc)
    alpha = src[..., 3] > 10
    lab, n = ndimage.label(alpha)
    # المكوّن الرئيسي عند القطع (جسم الكلمة) يُقسم؛ وغيره ممن يعبر القطع ينتقل كاملًا
    main = set(np.unique(lab[top:bot + 1, xc])) - {0}
    out = np.zeros((H, W + L, 4), np.uint8)
    left = src[:, :xc].copy(); right = src[:, xc:].copy()
    forced = {int(lab[y, x]) for x, y in FORCE_RIGHT.get(name, [])} - {0}
    movers = []
    for k in range(1, n + 1):
        if k in main:
            continue
        xs = np.where((lab == k).any(0))[0]
        if xs.min() < xc <= xs.max() or k in forced:
            movers.append(k)
    lo = ro = 0   # كم يتجاوز ما ينتقل يسارًا/يمينًا حدّ القطع (ليبقى عمود المدّ نظيفًا)
    for k in movers:
        m = lab == k
        # يتبع جهة أغلب كتلته
        xs = np.where(m)[1]
        go_right = k in forced or ((xs >= xc).mean() >= 0.5 if SIDE_DEFAULT == 'mass' else (xs >= xc).mean() >= 0.35)
        if go_right: ro = max(ro, xc - int(xs.min()))
        else: lo = max(lo, int(xs.max()) - xc + 1)
        pix = src * m[..., None]
        left[m[:, :xc]] = 0; right[m[:, xc:]] = 0
        if go_right:
            shifted = np.zeros((H, W + L, 4), np.uint8); shifted[:, L:] = pix
        else:
            shifted = np.zeros((H, W + L, 4), np.uint8); shifted[:, :W] = pix
        out = np.maximum(out, shifted)
    out[:, :xc] = np.maximum(out[:, :xc], left)
    out[:, xc + L:] = np.maximum(out[:, xc + L:], right)
    out[:, xc:xc + L] = np.maximum(out[:, xc:xc + L], np.repeat(col, L, axis=1))
    if info:
        return Image.fromarray(out), xc + L / 2, top, bot, len(movers), lo, ro
    return Image.fromarray(out), xc + L / 2, top, bot, len(movers)
