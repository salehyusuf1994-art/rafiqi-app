import SwiftUI
import WidgetKit

// MARK: - اليوم والصلاة (متوسط) — ويدجت «الصلاة: اليوم والصلاة» و«الساعة: اليوم والساعة والصلاة»
//
// التصميم المعتمد (ديسمبر ٢٠٢٦):
//  • التاريخان فوق: اسم الشهر كبيرًا ورقم اليوم في وسطه فوق كشيدة، والسنة بجانبه؛ والفاصل بينهما ثابت في منتصف الويدجت
//    والتاريخان متناظران عليه (كلٌّ ملاصق له بنفس المسافة)
//  • اسم اليوم بالخط الكبير (ومع الساعة: الوقت خافتًا خلفه)
//  • الصلوات الست ومنتصف الليل: الأسماء بمقياس واحد والأوقات على سطر واحد، والقادم في كبسولة
//  • «مضى على» السابقة باهتة و«باقي على» القادمة واضحة، والفاصل بينهما في المنتصف أيضًا

/// مقاييس التصميم عند ٣٦٤×١٧٠ نقطة (الآيفون ١٧ برو ماكس)، وتتناسب مع غيره
private enum DP {
    static let W: CGFloat = 364, H: CGFloat = 170
    static let monthS: CGFloat = 0.44, yearRatio: CGFloat = 0.40 / 0.44
    static let rowBudget: CGFloat = 32.67      // أقصى ارتفاع لصف التاريخ (نقاط)
    static let sep: CGFloat = 8, outer: CGFloat = 10
    static let dayH: CGFloat = 54
    static let nameH: CGFloat = 22, timeH: CGFloat = 18, timeSize: CGFloat = 13.5
    static let bottomH: CGFloat = 20, timerSize: CGFloat = 14
}

struct DayPrayersMView: View {
    let entry: HEntry
    var clock = false
    var body: some View {
        let sz = entry.size.width > 10 && entry.size.height > 10 ? entry.size : CGSize(width: DP.W, height: DP.H)
        let u = min(sz.width / DP.W, sz.height / DP.H)
        Root(entry: entry) {
            VStack(spacing: 0) {
                DatesKRow(date: entry.date, width: sz.width, u: u)
                ZStack {
                    if clock {
                        // الساعة خلفية باهتة كبيرة (لا تُقرأ مع حروف اسم اليوم كأنها جزء منه)
                        Digits(text: hm12(entry.date), size: 76 * u, color: .white, bold: true, tight: true)
                            .mask(LinearGradient(colors: [.white.opacity(0.30), .white.opacity(0.03)], startPoint: .top, endPoint: .bottom))
                            .environment(\.layoutDirection, .leftToRight)
                    }
                    Fit("wd\(Cal.weekday(entry.date))_t", 240 * u, DP.dayH * u)
                }
                .frame(height: DP.dayH * u)
                Color.clear.frame(height: 2 * u)
                Prayers7Row(date: entry.date, width: sz.width, u: u)
                Color.clear.frame(height: 4 * u)
                Rectangle().fill(Color.white.opacity(0.2)).frame(width: sz.width - 44 * u, height: 1)
                Color.clear.frame(height: 4 * u)
                AgoLeftRow(date: entry.date, width: sz.width, u: u)
            }
            .frame(width: sz.width, height: sz.height)
        }
    }
}

// MARK: - التاريخان

/// نصف التاريخ: الشهر (بالكشيدة أو بالشكل العادي) والسنة
private struct DateHalf {
    let k: KMonth?
    /// الشكل العادي (الإنجليزية، أو شهر حروفه منفصلة): اليوم والشهر كسطر خط
    let plain: [String]
    let year: String

    func monthW(_ s: CGFloat) -> CGFloat { k.map { $0.size.width * s } ?? lineWidth(plain, GAP_PX, s) }
    func yearW(_ s: CGFloat) -> CGFloat { wOf(year, s) }
    var layTop: CGFloat { k?.layTop ?? 84 / PX }
    var bottom: CGFloat { k?.bottom ?? Kashida.descPx / PX }
}

struct DatesKRow: View {
    let date: Date
    let width: CGFloat
    let u: CGFloat
    @Environment(\.wfont) private var wf

    private func half(greg: Bool, plain: Bool) -> DateHalf {
        let c = Cal.dmy(date, greg: greg)
        let k = Kashida.month(greg: greg, m: c.m, day: c.d, font: wf, plain: plain)
        return DateHalf(k: k, plain: ["dg\(c.d)", (greg ? "gm" : "hm") + "\(c.m)"], year: yLine(c.y, greg: greg))
    }

    var body: some View {
        // المقاس: الأكبر الذي يتسع له نصف الويدجت، وارتفاع الصف (الأشهر العالية جدًا تصغر قليلًا)
        let g0 = half(greg: true, plain: false), h0 = half(greg: false, plain: false)
        let gapK: CGFloat = GAP_PX / PX * 1.2 * DP.yearRatio
        let room = width / 2 - (DP.outer + DP.sep) * u
        let perS = max(g0.monthW(1) + g0.yearW(DP.yearRatio) + gapK, h0.monthW(1) + h0.yearW(DP.yearRatio) + gapK)
        let top = min(g0.layTop, h0.layTop)
        let desc = max(g0.bottom, h0.bottom)
        let s = min(DP.monthS * u, room / perS, DP.rowBudget * u / max(1, desc - top))
        let sy = s * DP.yearRatio
        // الزخرفة الرمادية للثلث تحت هذا المقياس تصير ضجيجًا (نفس قاعدة صور الخط في التطبيق)
        let plainOrn = s < 0.42
        let g = plainOrn ? half(greg: true, plain: true) : g0
        let h = plainOrn ? half(greg: false, plain: true) : h0
        let base = (LINE_UP / PX - top) * s          // خط الأساس داخل الصف
        let rowH = (desc - top) * s + u
        let mid = width / 2
        let sep = DP.sep * u, gap = gapK * s
        let en = Lang.isEN
        // العربية: الميلادي يمين والهجري يسار؛ الإنجليزية بالعكس (كما في بقية الويدجت)
        let right = en ? h : g, left = en ? g : h
        ZStack(alignment: .topLeading) {
            // النصف الأيمن: يبدأ من الفاصل — السنة ملاصقة له (العربية) ثم الشهر
            halfView(right, s: s, sy: sy, base: base, edge: mid + sep, toRight: true, gap: gap)
            // النصف الأيسر: ينتهي عند الفاصل — الشهر ملاصق له ثم السنة
            halfView(left, s: s, sy: sy, base: base, edge: mid - sep, toRight: false, gap: gap)
            // الفاصل ثابت في منتصف الويدجت، على وسط جسم الحروف
            Rectangle().fill(TXT.opacity(0.42))
                .frame(width: 1, height: 20 * u)
                .offset(x: mid - 0.5, y: base - (LINE_UP - 150) / PX * s - 10 * u)
        }
        .frame(width: width, height: rowH, alignment: .topLeading)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// toRight: النصف يمتد يمين الحد (edge = حافته اليسرى)؛ وإلا يمتد يساره (edge = حافته اليمنى)
    @ViewBuilder
    private func halfView(_ d: DateHalf, s: CGFloat, sy: CGFloat, base: CGFloat, edge: CGFloat, toRight: Bool, gap: CGFloat) -> some View {
        let mw = d.monthW(s), yw = d.yearW(sy)
        let en = Lang.isEN
        // ترتيب القراءة: العربية «الشهر ثم السنة» من اليمين (السنة يسار الشهر)،
        // والإنجليزية «اليوم الشهر السنة» من اليسار (السنة يمين الشهر)
        let x0 = toRight ? edge : edge - (mw + gap + yw)
        let monthX = en ? x0 : x0 + yw + gap
        let yearX = en ? x0 + mw + gap : x0
        let monthTop = base - LINE_UP / PX * s
        let yearTop = base - LINE_UP / PX * sy
        Group {
            if let k = d.k {
                KMonthView(m: k, s: s)
            } else {
                CLine(names: d.plain, s: s)
                    .environment(\.layoutDirection, en ? .leftToRight : .rightToLeft)
                    .frame(width: mw, height: 323 / PX * s)
            }
        }
        .offset(x: monthX, y: monthTop)
        CImg(name: d.year, s: sy)
            .offset(x: yearX, y: yearTop)
    }
}

// MARK: - الصلوات الست ومنتصف الليل

struct Prayers7Row: View {
    let date: Date
    let width: CGFloat
    let u: CGFloat
    var body: some View {
        let list = Prayer.dayTimesWithMidnight(Prayer.listDayWithMidnight(date))
        let next = Prayer.prevNext(at: date).next
        let sPr = prayerNameScale(u)
        let midW = max(wOf("pr_midnight_t", sPr) + 4 * u, 52 * u)
        let col = (width - 24 * u - midW) / 6
        HStack(spacing: 0) {
            ForEach(Array(list.enumerated()), id: \.offset) { _, p in
                let on = abs(p.time.timeIntervalSince(next.time)) < 1
                VStack(spacing: 2 * u) {
                    CImg(name: "pr_\(p.key.rawValue)_t", s: sPr, opacity: on ? 1 : 0.82)
                        .frame(height: DP.nameH * u)
                    Digits(text: hm12(p.time), size: DP.timeSize * u, color: on ? .white : TXT.opacity(0.74), bold: on)
                        .padding(.horizontal, 6 * u).padding(.vertical, 1)
                        .background {
                            if on {
                                Capsule().fill(Color.white.opacity(0.14))
                                    .overlay(Capsule().stroke(Color.white.opacity(0.6), lineWidth: 1))
                            }
                        }
                        .frame(height: DP.timeH * u)
                }
                .frame(width: p.key == .midnight ? midW : col)
            }
        }
        .frame(width: width - 24 * u)
    }
}

/// مقياس أسماء الصلوات: واحد للجميع (أصغر مقياس يتسع له أطولها)، كما في بقية الويدجت
func prayerNameScale(_ u: CGFloat) -> CGFloat {
    ["fajr", "sunrise", "dhuhr", "jumuah", "asr", "maghrib", "isha"].map { fitS("pr_\($0)_t", 44 * u, 19 * u * 1.25) }.min() ?? 0.2
}

// MARK: - مضى | باقي

struct AgoLeftRow: View {
    let date: Date
    let width: CGFloat
    let u: CGFloat
    @Environment(\.wfont) private var wf
    var body: some View {
        let st = Prayer.prevNext(at: date)
        let sPr = prayerNameScale(u)
        let labS = fitS("lbl_leftto_t", 62 * u, 19 * u)
        let tsz = DP.timerSize * u
        let upW = timerWidth(date.timeIntervalSince(st.prev.time), tsz, wf)
        let downW = timerWidth(st.next.time.timeIntervalSince(date), tsz, wf)
        let mid = width / 2, sep = 10 * u, sp = 5 * u
        // العرض: إن ضاق النصف (منتصف الليل اسم طويل) تصغر الصور قليلًا فقط
        let wR = wOf("lbl_agoto_t", labS) + wOf("pr_\(st.prev.key.rawValue)_t", sPr) + upW + 2 * sp
        let wL = wOf("lbl_leftto_t", labS) + wOf("pr_\(st.next.key.rawValue)_t", sPr) + downW + 2 * sp
        let room = width / 2 - sep - 8 * u
        let f = min(1, room / max(wR, wL))
        let en = Lang.isEN
        ZStack(alignment: .topLeading) {
            // العربية: «مضى على» يمين الفاصل و«باقي على» يساره؛ الإنجليزية بالعكس
            half(label: "lbl_agoto_t", key: st.prev.key, labS: labS * f, sPr: sPr * f, timerW: upW, tsz: tsz,
                 edge: en ? mid - sep : mid + sep, toRight: !en, op: 0.62) {
                CountUp(from: st.prev.time, size: tsz, color: .white, width: upW, at: date)
            }
            half(label: "lbl_leftto_t", key: st.next.key, labS: labS * f, sPr: sPr * f, timerW: downW, tsz: tsz,
                 edge: en ? mid + sep : mid - sep, toRight: en, op: 1) {
                CountDown(to: st.next.time, size: tsz, color: .white, width: downW, at: date)
            }
            Rectangle().fill(TXT.opacity(0.42)).frame(width: 1, height: 15 * u)
                .offset(x: mid - 0.5, y: (DP.bottomH - 15) / 2 * u)
        }
        .frame(width: width, height: DP.bottomH * u, alignment: .topLeading)
        .environment(\.layoutDirection, .leftToRight)
    }

    /// نصف: التسمية واسم الصلاة والعدّاد — العدّاد ملاصق للفاصل في نصف «مضى»، والتسمية ملاصقة له في نصف «باقي»
    @ViewBuilder
    private func half<T: View>(label: String, key: PKey, labS: CGFloat, sPr: CGFloat, timerW: CGFloat, tsz: CGFloat,
                               edge: CGFloat, toRight: Bool, op: Double, @ViewBuilder timer: () -> T) -> some View {
        let lw = wOf(label, labS), nw = wOf("pr_\(key.rawValue)_t", sPr), sp = 5 * u
        let total = lw + sp + nw + sp + timerW
        let x0 = toRight ? edge : edge - total
        let h = DP.bottomH * u
        // من اليسار إلى اليمين: العدّاد، اسم الصلاة، التسمية (قراءة عربية من اليمين) — وفي الإنجليزية بالعكس
        let en = Lang.isEN
        HStack(spacing: sp) {
            if en {
                CImg(name: label, s: labS, opacity: 0.85 * op)
                CImg(name: "pr_\(key.rawValue)_t", s: sPr, opacity: op)
                timer().opacity(op)
            } else {
                timer().opacity(op)
                CImg(name: "pr_\(key.rawValue)_t", s: sPr, opacity: op)
                CImg(name: label, s: labS, opacity: 0.85 * op)
            }
        }
        .frame(width: total, height: h)
        .offset(x: x0, y: 0)
    }
}

/// عرض العدّاد «س:دد:ثث» بخط أرقام الويدجت — يُحجز له بالضبط فيلتصق بالفاصل بنفس المسافة
func timerWidth(_ secs: TimeInterval, _ size: CGFloat, _ font: WFont) -> CGFloat {
    let t = max(0, Int(secs))
    // يتسع لساعة إضافية (يمر الوقت داخل المدخل الواحد)
    let h = (t + 3600) / 3600
    let s = ar(String(format: "%d:%02d:%02d", h, 59, 59))
    let ps = font.digitsPS ?? "HilalDigits-Bold"
    let k: CGFloat = font.digitsPS == nil ? 1 : (font == .ruqaa ? 1.2 : font == .tajawal ? 1.1 : 0.96)
    guard let f = UIFont(name: ps, size: size * k) else { return size * 4.6 }
    return (s as NSString).size(withAttributes: [.font: f]).width.rounded(.up) + 2
}
