import SwiftUI
import UIKit
import CoreText

// MARK: - الشهر بالكشيدة: اسم الشهر كبيرًا ورقم اليوم في وسطه فوق كشيدة من جرّة القلم نفسها

/// موضع الكشيدة في صورة شهر بالثلث (بكسل الصورة: ٣ لكل نقطة) — يولّدها tools/calli/make_kashida.py
struct KJoint {
    /// بداية الكشيدة الأولية في الصورة
    let start: Int
    /// عرضها الأولي (يتسع لما انتقل حولها من حركات وزخارف)
    let base: Int
    /// عمود وصلة نظيف داخلها: يُمدّ بقدر عرض رقم اليوم
    let col: Int
    /// أعلى الوصلة وأسفلها
    let top: Int
    let bottom: Int
    /// أعلى ما يُحسب في التخطيط (جسم الحروف؛ الحركات الصغيرة فوقه ترتفع قليلًا)
    let layTop: Int
    let width: Int
}

/// شهر جاهز للرسم: الصورة كاملة، والرقم وموضعه — بالنقاط عند المقياس ١ (مثل صور الخط)
struct KMonth {
    let img: UIImage
    let num: UIImage
    let numRect: CGRect
    /// أعلى الحبر المحسوب في التخطيط، وأسفل أعمق نزول (من أعلى الصورة)
    let layTop: CGFloat
    let bottom: CGFloat
    let label: String
    var size: CGSize { img.size }
}

enum Kashida {
    /// مواضع الكشيدة في صور الثلث (gmkN / hmkN) — من tools/calli/make_kashida.py
    static let table: [String: KJoint] = [
        "gmk1": KJoint(start: 156, base: 6, col: 159, top: 201, bottom: 212, layTop: 84, width: 259),
        "gmk2": KJoint(start: 82, base: 6, col: 85, top: 202, bottom: 212, layTop: 104, width: 291),
        "gmk3": KJoint(start: 301, base: 6, col: 304, top: 202, bottom: 212, layTop: 84, width: 363),
        "gmk4": KJoint(start: 115, base: 6, col: 118, top: 201, bottom: 212, layTop: 64, width: 289),
        "gmk5": KJoint(start: 179, base: 6, col: 182, top: 202, bottom: 212, layTop: 84, width: 241),
        "gmk6": KJoint(start: 101, base: 6, col: 104, top: 202, bottom: 212, layTop: 104, width: 264),
        "gmk7": KJoint(start: 101, base: 6, col: 104, top: 202, bottom: 212, layTop: 84, width: 259),
        "gmk8": KJoint(start: 167, base: 6, col: 170, top: 202, bottom: 212, layTop: 52, width: 450),
        "gmk9": KJoint(start: 201, base: 6, col: 204, top: 200, bottom: 211, layTop: 104, width: 367),
        "gmk10": KJoint(start: 167, base: 6, col: 170, top: 202, bottom: 212, layTop: 64, width: 325),
        "gmk11": KJoint(start: 170, base: 6, col: 173, top: 200, bottom: 211, layTop: 90, width: 315),
        "gmk12": KJoint(start: 176, base: 6, col: 179, top: 202, bottom: 212, layTop: 95, width: 380),
        "hmk1": KJoint(start: 197, base: 6, col: 200, top: 202, bottom: 212, layTop: 62, width: 339),
        "hmk2": KJoint(start: 120, base: 6, col: 123, top: 201, bottom: 212, layTop: 66, width: 220),
        "hmk3": KJoint(start: 71, base: 6, col: 74, top: 212, bottom: 223, layTop: 82, width: 549),
        "hmk4": KJoint(start: 82, base: 24, col: 85, top: 202, bottom: 212, layTop: 87, width: 551),
        "hmk5": KJoint(start: 554, base: 6, col: 557, top: 202, bottom: 212, layTop: 82, width: 715),
        "hmk6": KJoint(start: 571, base: 6, col: 574, top: 202, bottom: 212, layTop: 84, width: 732),
        "hmk7": KJoint(start: 131, base: 6, col: 134, top: 201, bottom: 212, layTop: 62, width: 326),
        "hmk8": KJoint(start: 209, base: 6, col: 212, top: 202, bottom: 212, layTop: 84, width: 365),
        "hmk9": KJoint(start: 179, base: 6, col: 182, top: 201, bottom: 212, layTop: 84, width: 430),
        "hmk10": KJoint(start: 202, base: 6, col: 205, top: 202, bottom: 212, layTop: 66, width: 297),
        "hmk11": KJoint(start: 245, base: 6, col: 248, top: 201, bottom: 212, layTop: 84, width: 493),
        "hmk12": KJoint(start: 81, base: 6, col: 84, top: 201, bottom: 212, layTop: 136, width: 482),
    ]

    /// مفصل الكشيدة في نص الشهر (عدد الحروف قبلها) للخطوط الأخرى — نفس مواضع الثلث تقريبًا:
    /// ينـاير، فبرايـر، مـارس، أبريـل، مـايو، يونيـو، يوليـو، أغسطـس، سبتـمبر، أكتـوبر، نوفـمبر، ديسـمبر
    static let gmJoint: [Int?] = [2, 5, 1, 4, 1, 4, 4, 4, 3, 3, 3, 3]
    /// محـرم، صـفر، ربـيع، ربـيع، جمـادى، جمـادى، رجـب، شعـبان، رمضـان، شـوال، ذو الـقعدة، ذو الحجـة
    static let hmJoint: [Int?] = [2, 1, 2, 2, 2, 2, 2, 2, 3, 1, 5, 7]
    /// الأشهر الشامية: آذار وآب حروفهما كلها منفصلة فلا كشيدة (يُرسمان بالشكل العادي)
    static let gsJoint: [Int?] = [1, 2, nil, 3, 2, 3, 2, nil, 3, 2, 2, 1]

    /// خطوط بلا حرف المدّ «ـ» (أو تتجاهله): الجسر بين نصفي الكلمة يُرسم بارتفاع وصلة الخط نفسه (نسبة من حجم الخط)،
    /// مقيسة من ملفات الخطوط عند طرف الوصلة في عدة أشهر
    static let bridge: [WFont: (lo: CGFloat, hi: CGFloat)] = [
        .ruqaa: (0.002, 0.052), .nastaliq: (-0.066, -0.046), .blaka: (0.116, 0.141),
    ]

    /// ارتفاع الرقم، والفراغ حوله فوق الكشيدة، وبين أسفله وأعلى الوصلة — بكسل صورة السطر (٣ لكل نقطة)
    /// (الرقم بارتفاع جسم الحروف تقريبًا، ومسافة واضحة فوق الكشيدة وعن الحرفين على جانبيه)
    static let digitPx: CGFloat = 96
    static let padPx: CGFloat = 26
    static let gapPx: CGFloat = 24
    /// أعمق نزول يُحجز تحت خط الأساس لأي شهر بالثلث (ذيل الراء وكسرتها…) — بكسل
    static let descPx: CGFloat = 290

    private static var cache: [String: KMonth] = [:]
    private static var order: [String] = []
    private static let lock = NSLock()

    /// الشهر بالكشيدة ورقم اليوم، أو nil (الإنجليزية، أو شهر حروفه منفصلة) فيُرسم بالشكل العادي
    static func month(greg: Bool, m: Int, day: Int, font: WFont, plain: Bool) -> KMonth? {
        guard !Lang.isEN, (1...12).contains(m) else { return nil }
        let shami = greg && Calli.shami
        let numText = ar(day)
        let key = "\(font.rawValue)|\(greg)|\(m)|\(numText)|\(plain)|\(shami)|\(Settings.westernDigits)"
        lock.lock(); let hit = cache[key]; lock.unlock()
        if let hit { return hit }
        guard let num = number(numText, font: font) else { return nil }
        // طول الكشيدة: عرض الرقم وفراغ على جانبيه
        let run = num.size.width + 2 * padPx / PX
        var out: KMonth?
        let label = greg ? (shami ? Words.gs[m - 1] : Words.gm[m - 1]) : Words.hm[m - 1]
        if font == .thuluth, !shami, let j = table[(greg ? "gmk" : "hmk") + "\(m)"] {
            let extra = max(0, Int((run * PX).rounded(.up)) - j.base)
            if let img = thuluth((greg ? "gmk" : "hmk") + "\(m)", j: j, plain: plain, extra: extra) {
                let mid = (CGFloat(j.start) + CGFloat(j.base + extra) / 2) / PX
                let bottom = (CGFloat(j.top) - gapPx) / PX
                out = KMonth(img: img, num: num,
                             numRect: CGRect(x: mid - num.size.width / 2, y: bottom - num.size.height,
                                             width: num.size.width, height: num.size.height),
                             layTop: min(CGFloat(j.layTop) / PX, bottom - num.size.height), bottom: descPx / PX,
                             label: "\(numText) \(label)")
            }
        } else {
            let joints = greg ? (shami ? gsJoint : gmJoint) : hmJoint
            if let jn = joints[m - 1] {
                let box = Calli.size(greg ? "gm\(m)" : "hm\(m)")
                if let t = text(label, joint: jn, font: font, boxW: box.width, run: run) {
                    let bottom = t.strokeTop - gapPx / PX
                    out = KMonth(img: t.img, num: num,
                                 numRect: CGRect(x: (t.start + t.end) / 2 - num.size.width / 2, y: bottom - num.size.height,
                                                 width: num.size.width, height: num.size.height),
                                 layTop: min(t.layTop, bottom - num.size.height), bottom: max(descPx / PX, t.bottom),
                                 label: "\(numText) \(label)")
                }
            }
        }
        if let out {
            lock.lock()
            cache[key] = out; order.append(key)
            // ذاكرة الويدجت محدودة: آخر ثمانية أشهر فقط
            while order.count > 8 { cache.removeValue(forKey: order.removeFirst()) }
            lock.unlock()
        }
        return out
    }

    // MARK: الثلث: صورة الشهر الأصلية تُقص عند عمود الوصلة النظيف ويُمدّ بقدر الرقم

    static func thuluth(_ name: String, j: KJoint, plain: Bool, extra: Int) -> UIImage? {
        guard let src = Calli.png(plain ? name + "_n" : name) ?? Calli.png(name), let cg = src.cgImage else { return nil }
        let W = cg.width, H = cg.height
        guard j.col > 0, j.col + 1 < W,
              let left = cg.cropping(to: CGRect(x: 0, y: 0, width: j.col, height: H)),
              let mid = cg.cropping(to: CGRect(x: j.col, y: 0, width: 1, height: H)),
              let right = cg.cropping(to: CGRect(x: j.col + 1, y: 0, width: W - j.col - 1, height: H)) else { return nil }
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = 1
        fmt.opaque = false
        let img = UIGraphicsImageRenderer(size: CGSize(width: W + extra, height: H), format: fmt).image { c in
            // بلا تنعيم عند المدّ: العمود يتكرر كما هو فتبقى الكشيدة بنفس سماكة الوصلة وحوافها
            c.cgContext.interpolationQuality = .none
            UIImage(cgImage: left).draw(in: CGRect(x: 0, y: 0, width: j.col, height: H))
            UIImage(cgImage: mid).draw(in: CGRect(x: j.col, y: 0, width: extra + 1, height: H))
            UIImage(cgImage: right).draw(in: CGRect(x: j.col + 1 + extra, y: 0, width: W - j.col - 1, height: H))
        }
        guard let out = img.cgImage else { return nil }
        return UIImage(cgImage: out, scale: PX, orientation: .up)
    }

    // MARK: الخطوط الأخرى: الكلمة بخطها وحرف المدّ «ـ» عند المفصل، أو جسر بارتفاع وصلة الخط

    struct TextOut { let img: UIImage; let start: CGFloat; let end: CGFloat; let strokeTop: CGFloat; let layTop: CGFloat; let bottom: CGFloat }

    private static func line(_ s: String, _ font: CTFont) -> CTLine {
        let attrs: [NSAttributedString.Key: Any] = [
            NSAttributedString.Key(kCTFontAttributeName as String): font,
            NSAttributedString.Key(kCTForegroundColorAttributeName as String): UIColor.white.cgColor,
        ]
        return CTLineCreateWithAttributedString(NSAttributedString(string: s, attributes: attrs))
    }

    static func text(_ word: String, joint: Int, font: WFont, boxW: CGFloat, run: CGFloat) -> TextOut? {
        guard UIFont(name: font.ps, size: 20) != nil else { return nil }
        let t = font == .thuluth ? word : AltWord.plain(word)
        let chars = Array(t)
        guard joint > 0, joint < chars.count else { return nil }
        let prefix = String(chars[..<joint]), suffix = String(chars[joint...])
        let ct = CTFontCreateWithName(font.ps as CFString, 100, nil)
        // المقياس نفسه الذي ترسم به صور الخطوط الأخرى هذا الشهر (فلا يختلف حجمه عن بقية الويدجت)
        let plainInk = CTLineGetBoundsWithOptions(line(t, ct), .useGlyphPathBounds)
        guard plainInk.width > 1, plainInk.height > 1 else { return nil }
        let up = LINE_UP / PX * 0.80, dn = LINE_DN / PX * 0.80
        let k = min(boxW * 0.98 / plainInk.width, up / max(1, plainInk.maxY),
                    plainInk.minY < 0 ? dn / -plainInk.minY : .greatestFiniteMagnitude)
        let margin = max(1, (boxW - plainInk.width * k) / 2)
        let baseY = LINE_UP / PX
        let H = 323 / PX
        let runU = run / k
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = PX
        fmt.opaque = false

        if let br = bridge[font] {
            // نصفا الكلمة بأشكال الاتصال (‍) وبينهما جسر بارتفاع وصلة الخط
            let zwj = "\u{200D}"
            let a = line(prefix + zwj, ct), b = line(zwj + suffix, ct)
            let ia = CTLineGetBoundsWithOptions(a, .useGlyphPathBounds), ib = CTLineGetBoundsWithOptions(b, .useGlyphPathBounds)
            let total = ib.width + runU + ia.width
            let W = margin * 2 + total * k
            let lo = br.lo * 100, hi = br.hi * 100
            let img = UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: fmt).image { c in
                let g = c.cgContext
                g.textMatrix = .identity
                g.translateBy(x: margin, y: baseY)
                g.scaleBy(x: k, y: -k)
                // الجزء الثاني يسارًا، والجسر، ثم الجزء الأول يمينًا
                // موضع النص ليس من حالة الرسم: بعد كل سطر يتقدّم بعرضه، فيُصفَّر قبل كل سطر وإلا انزاح الثاني خارج الصورة
                g.saveGState(); g.translateBy(x: -ib.minX, y: 0); g.textPosition = .zero; CTLineDraw(b, g); g.restoreGState()
                g.setFillColor(UIColor.white.cgColor)
                g.fill(CGRect(x: ib.width - 0.6, y: lo, width: runU + 1.2, height: hi - lo))
                g.saveGState(); g.translateBy(x: ib.width + runU - ia.minX, y: 0); g.textPosition = .zero; CTLineDraw(a, g); g.restoreGState()
            }
            let topU = max(ia.maxY, ib.maxY, hi), botU = min(ia.minY, ib.minY, lo)
            return TextOut(img: img, start: margin + ib.width * k, end: margin + (ib.width + runU) * k,
                           strokeTop: baseY - hi * k, layTop: baseY - topU * k, bottom: baseY - botU * k)
        }

        // حرف المدّ نفسه بقدر عرض الرقم
        var ch: UniChar = 0x0640
        var g0: CGGlyph = 0
        guard CTFontGetGlyphsForCharacters(ct, &ch, &g0, 1), g0 != 0 else { return nil }
        var adv = CGSize.zero
        CTFontGetAdvancesForGlyphs(ct, .horizontal, &g0, &adv, 1)
        guard adv.width > 1 else { return nil }
        var gb = CGRect.zero
        CTFontGetBoundingRectsForGlyphs(ct, .horizontal, &g0, &gb, 1)
        // عدد حروف المدّ: يُقاس الطول الفعلي بعد التشكيل (بعض الخطوط تبدّل شكل المدّ حسب موضعه) حتى يتسع للرقم
        var n = max(1, Int((runU / adv.width).rounded(.up)))
        let p = prefix.utf16.count
        var l2 = line(prefix + String(repeating: "\u{0640}", count: n) + suffix, ct)
        func span(_ l: CTLine, _ n: Int) -> CGFloat {
            abs(CTLineGetOffsetForStringIndex(l, p + n, nil) - CTLineGetOffsetForStringIndex(l, p, nil))
        }
        var tries = 0
        while span(l2, n) < runU - 0.01, tries < 40 {
            n += 1; tries += 1
            l2 = line(prefix + String(repeating: "\u{0640}", count: n) + suffix, ct)
        }
        guard span(l2, n) >= runU - 0.01 else { return nil }
        let ink = CTLineGetBoundsWithOptions(l2, .useGlyphPathBounds)
        let x1 = CTLineGetOffsetForStringIndex(l2, p, nil), x2 = CTLineGetOffsetForStringIndex(l2, p + n, nil)
        let W = margin * 2 + ink.width * k
        let ox = margin - ink.minX * k
        let img = UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: fmt).image { c in
            let g = c.cgContext
            g.textMatrix = .identity
            g.translateBy(x: ox, y: baseY)
            g.scaleBy(x: k, y: -k)
            g.textPosition = .zero
            CTLineDraw(l2, g)
        }
        return TextOut(img: img, start: ox + min(x1, x2) * k, end: ox + max(x1, x2) * k,
                       strokeTop: baseY - gb.maxY * k, layTop: baseY - ink.maxY * k, bottom: baseY - ink.minY * k)
    }

    // MARK: رقم اليوم

    /// الرقم بخط أرقام الويدجت (العريض)، بارتفاع ثابت مهما كانت أرقامه فلا يكبر يوم ويصغر آخر.
    /// مع «الأرقام الإنجليزية»: أرقام رفيقي عربية الشكل دائمًا، فيُرسم الرقم بخط الويدجت نفسه مثل السنة بجانبه
    static func number(_ s: String, font: WFont) -> UIImage? {
        let latin = Settings.westernDigits || Lang.isEN
        let ps = font.digitsPS ?? (latin ? font.ps : "HilalDigits-Bold")
        guard UIFont(name: ps, size: 20) != nil else { return nil }
        let ct = CTFontCreateWithName(ps as CFString, 100, nil)
        let l = line(s, ct)
        let ink = CTLineGetBoundsWithOptions(l, .useGlyphPathBounds)
        let ref = CTLineGetBoundsWithOptions(line(Settings.westernDigits || Lang.isEN ? "2345678" : "٢٣٤٥٦٧٨", ct), .useGlyphPathBounds)
        guard ink.width > 1, ref.height > 1 else { return nil }
        let k = digitPx / PX / ref.height
        let W = ink.width * k + 2, H = ref.maxY * k + 1
        let fmt = UIGraphicsImageRendererFormat()
        fmt.scale = PX
        fmt.opaque = false
        return UIGraphicsImageRenderer(size: CGSize(width: W, height: H), format: fmt).image { c in
            let g = c.cgContext
            g.textMatrix = .identity
            // أسفل الصورة = خط أساس الأرقام
            g.translateBy(x: 1 - ink.minX * k, y: H - 0.5)
            g.scaleBy(x: k, y: -k)
            g.textPosition = .zero
            CTLineDraw(l, g)
        }
    }
}

/// الشهر بالكشيدة: الصورة بلون الخط، والرقم بتدرّج خفيف (أعلاه كامل وأسفله أخف)
struct KMonthView: View {
    let m: KMonth
    let s: CGFloat
    var body: some View {
        ZStack(alignment: .topLeading) {
            Image(uiImage: m.img).renderingMode(.template).resizable().interpolation(.high)
                .foregroundStyle(TXT)
                .frame(width: m.size.width * s, height: m.size.height * s)
            Image(uiImage: m.num).renderingMode(.template).resizable().interpolation(.high)
                .foregroundStyle(LinearGradient(colors: [TXT, TXT.opacity(0.55)], startPoint: .top, endPoint: .bottom))
                .frame(width: m.numRect.width * s, height: m.numRect.height * s)
                .offset(x: m.numRect.minX * s, y: m.numRect.minY * s)
        }
        .frame(width: m.size.width * s, height: m.size.height * s, alignment: .topLeading)
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: m.label))
    }
}
