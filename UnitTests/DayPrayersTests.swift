import XCTest
import UIKit
@testable import Hilal

/// ويدجت «اليوم والصلاة» (ديسمبر ٢٠٢٦): قائمة الصلوات مع منتصف الليل، والشهر بالكشيدة ورقم اليوم في وسطه
final class DayPrayersTests: XCTestCase {
    private var saved: [String: Any?] = [:]
    private let keys = ["lat", "lng", "loc_mode", "place", "place_tz", "calc_method"]
    private let riyadh = TimeZone(identifier: "Asia/Riyadh")!
    private var oldTZ = NSTimeZone.default

    override func setUp() {
        super.setUp()
        oldTZ = NSTimeZone.default
        for k in keys { saved[k] = AppGroup.defaults.object(forKey: k) }
        NSTimeZone.default = riyadh
        Cal.testTimeZone = riyadh
        Settings.mode = "city"
        Settings.setCity(name: "المدينة المنورة", lat: 24.4672, lng: 39.6111, tz: "Asia/Riyadh")
        Settings.methodID = "uqu"
    }

    override func tearDown() {
        NSTimeZone.default = oldTZ
        Cal.testTimeZone = nil
        for k in keys {
            if let v = saved[k] ?? nil { AppGroup.defaults.set(v, forKey: k) } else { AppGroup.defaults.removeObject(forKey: k) }
        }
        super.tearDown()
    }

    private func day(_ y: Int, _ m: Int, _ d: Int) -> Date {
        var g = Calendar(identifier: .gregorian); g.timeZone = riyadh
        return g.date(from: DateComponents(year: y, month: m, day: d, hour: 12))!
    }

    /// بعد العشاء تبقى قائمة اليوم حتى يمضي منتصف ليلته (فيكون هو القادم في الإطار)، ثم قائمة الغد
    func testListStaysOnTodayUntilMidnightPasses() {
        let g = Cal.gregCal
        for d in [day(2026, 12, 5), day(2027, 6, 21), day(2027, 3, 12)] {
            let start = g.startOfDay(for: d)
            let next = g.date(byAdding: .day, value: 1, to: start)!
            let m = Prayer.midnight(after: start)!.time
            let isha = Prayer.dayTimes(start)[5].time
            XCTAssertTrue(isha < m, "منتصف الليل بعد العشاء")
            XCTAssertEqual(g.startOfDay(for: Prayer.listDayWithMidnight(isha.addingTimeInterval(600))), start, "بعد العشاء: قائمة اليوم")
            XCTAssertEqual(g.startOfDay(for: Prayer.listDayWithMidnight(m.addingTimeInterval(-60))), start, "قبل منتصف الليل: قائمة اليوم")
            XCTAssertEqual(g.startOfDay(for: Prayer.listDayWithMidnight(m.addingTimeInterval(60))), next, "بعد منتصف الليل: قائمة الغد")
            XCTAssertEqual(g.startOfDay(for: Prayer.listDayWithMidnight(Prayer.dayTimes(start)[2].time)), start, "الظهر: قائمة اليوم")
            // القادم قبل منتصف الليل هو منتصف الليل نفسه، وهو في القائمة المعروضة
            let shown = Prayer.dayTimesWithMidnight(Prayer.listDayWithMidnight(m.addingTimeInterval(-60)))
            let nx = Prayer.prevNext(at: m.addingTimeInterval(-60)).next
            XCTAssertEqual(nx.key, .midnight)
            XCTAssertTrue(shown.contains { abs($0.time.timeIntervalSince(nx.time)) < 1 }, "القادم ظاهر في الصف")
            // وبعده القادم الفجر، وهو في قائمة الغد
            let after = m.addingTimeInterval(60)
            let shown2 = Prayer.dayTimesWithMidnight(Prayer.listDayWithMidnight(after))
            let nx2 = Prayer.prevNext(at: after).next
            XCTAssertEqual(nx2.key, .fajr)
            XCTAssertTrue(shown2.contains { abs($0.time.timeIntervalSince(nx2.time)) < 1 })
            // «مضى» بعد منتصف الليل من العشاء
            XCTAssertEqual(Prayer.prevNext(at: after).prev.key, .isha)
        }
    }

    func testSevenTimesWithMidnightLast() {
        let t = Prayer.dayTimesWithMidnight(Cal.gregCal.startOfDay(for: day(2026, 12, 5)))
        XCTAssertEqual(t.count, 7)
        XCTAssertEqual(t.last?.key, .midnight)
        for i in 1..<t.count { XCTAssertTrue(t[i - 1].time < t[i].time, "الأوقات مرتبة") }
    }

    /// كل الأشهر لها كشيدة بالثلث (والشامية إلا آذار وآب): الصور موجودة بزخرفة وبلا زخرفة بالمقاس المسجّل،
    /// وعمود المدّ وصلة نظيفة
    func testThuluthKashidaTableAndImages() throws {
        let names = (1...12).map { "gmk\($0)" } + (1...12).map { "hmk\($0)" }
            + [1, 2, 4, 5, 6, 7, 9, 10, 11, 12].map { "gsk\($0)" }
        XCTAssertEqual(Kashida.table.count, names.count)
        for name in names {
            let j = try XCTUnwrap(Kashida.table[name], name)
            XCTAssertTrue(j.start <= j.col && j.col < j.start + j.base, name)
            for suf in ["", "_n"] {
                let img = try XCTUnwrap(Calli.png(name + suf), name + suf)
                let cg = try XCTUnwrap(img.cgImage)
                XCTAssertEqual(cg.width, j.width, name + suf)
                XCTAssertEqual(cg.height, 323, name + suf)
                // عمود المدّ: حبره كله داخل الوصلة
                let a = alphaColumn(cg, j.col)
                for (y, v) in a.enumerated() where v > 20 {
                    XCTAssertTrue(y >= j.top - 1 && y <= j.bottom + 1, "\(name + suf) حبر خارج الوصلة عند \(y)")
                }
                XCTAssertGreaterThan(a[(j.top + j.bottom) / 2], 200, name + suf)
            }
            // الشهر الممدود: أعرض من الأصل بقدر الكشيدة، وبنفس الارتفاع
            let out = try XCTUnwrap(Kashida.thuluth(name, j: j, plain: false, extra: 120))
            XCTAssertEqual(out.cgImage?.width, j.width + 120, name)
            XCTAssertEqual(out.size.height, 323 / 3, accuracy: 0.01)
        }
    }

    /// الخطوط الأخرى: الشهر يُبنى بحرف المدّ، والكشيدة تتسع لرقم اليوم ونصفا الكلمة متصلان بها؛
    /// والخطوط التي لا مدّ فيها (الرقعة والنستعليق وبلاكا) تبقى بالشكل العادي
    func testTextKashidaEveryFont() throws {
        let num = try XCTUnwrap(Kashida.number("٢٥", font: .thuluth))
        XCTAssertGreaterThan(num.size.width, 5)
        let run = num.size.width + 2 * Kashida.padPx / PX
        var words: [(String, Int?, String)] = []
        for m in 1...12 {
            words.append((Words.gm[m - 1], Kashida.gmJoint[m - 1], "gm\(m)"))
            words.append((Words.hm[m - 1], Kashida.hmJoint[m - 1], "hm\(m)"))
            words.append((Words.gs[m - 1], Kashida.gsJoint[m - 1], "gs\(m)"))
        }
        for font in WFont.allCases where font != .thuluth && UIFont(name: font.ps, size: 20) != nil {
            for (word, joint, box) in words {
                guard let jn = joint else { continue }
                let made = Kashida.text(word, joint: jn, font: font, boxW: Calli.size(box).width, run: run)
                if Kashida.noKashida.contains(font) {
                    XCTAssertNil(made, "\(font.rawValue) \(word): بلا كشيدة")
                    continue
                }
                let t = try XCTUnwrap(made, "\(font.rawValue) \(word)")
                XCTAssertGreaterThanOrEqual(t.end - t.start, run - 0.5, "\(font.rawValue) \(word): الكشيدة تتسع للرقم")
                XCTAssertTrue(t.start > 0 && t.end < t.img.size.width, "\(font.rawValue) \(word)")
                XCTAssertTrue(t.strokeTop > 20 && t.strokeTop < 323 / 3, "\(font.rawValue) \(word)")
                // نصفا الكلمة متصلان بالكشيدة من الجهتين (لا ينزاح نصف خارج الصورة ولا يبتعد عنها)
                let cg = try XCTUnwrap(t.img.cgImage)
                let ink = inkColumns(cg)
                let sc = CGFloat(cg.width) / t.img.size.width
                let e1 = min(cg.width, Int((t.end + 2) * sc) + 1), e0 = min(Int(t.end * sc), e1 - 1)
                let s0 = max(0, Int((t.start - 2) * sc)), s1 = Int(t.start * sc) + 1
                XCTAssertTrue(ink[e0..<e1].contains(true), "\(font.rawValue) \(word): الجزء الأول ملاصق للكشيدة")
                XCTAssertTrue(ink[s0..<s1].contains(true), "\(font.rawValue) \(word): الجزء الثاني ملاصق للكشيدة")
                // الحبر لا يلامس حافتي الصورة (لا قصّ)
                XCTAssertFalse(ink.first! || ink.last!, "\(font.rawValue) \(word): مقصوص")
            }
        }
    }

    func testElapsedLabel() throws {
        XCTAssertNotNil(Calli.png("lbl_agoto_t"))
        XCTAssertNotNil(Calli.png("lbl_agoto_t_n"))
        XCTAssertEqual(Words.text("lbl_agoto_t"), "مضى على")
        XCTAssertEqual(Words.en("lbl_agoto_t"), "Since")
    }

    /// أعمدة فيها حبر (بكسل)
    private func inkColumns(_ cg: CGImage) -> [Bool] {
        let w = cg.width, h = cg.height
        var buf = [UInt8](repeating: 0, count: w * h * 4)
        let ctx = CGContext(data: &buf, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        ctx.draw(cg, in: CGRect(x: 0, y: 0, width: w, height: h))
        var out = [Bool](repeating: false, count: w)
        for y in 0..<h { for x in 0..<w where !out[x] && buf[(y * w + x) * 4 + 3] > 40 { out[x] = true } }
        return out
    }

    private func alphaColumn(_ cg: CGImage, _ x: Int) -> [UInt8] {
        let h = cg.height
        var buf = [UInt8](repeating: 0, count: h * 4)
        let ctx = CGContext(data: &buf, width: 1, height: h, bitsPerComponent: 8, bytesPerRow: 4,
                            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        // العمود x وحده؛ الرسم العادي يضع أول صف في الصورة أول صف في الذاكرة
        ctx.interpolationQuality = .none
        ctx.draw(cg, in: CGRect(x: -x, y: 0, width: cg.width, height: h))
        return (0..<h).map { buf[$0 * 4 + 3] }
    }
}
