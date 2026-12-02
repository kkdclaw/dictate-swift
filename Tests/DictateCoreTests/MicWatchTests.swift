import XCTest
@testable import DictateCore

final class MicWatchTests: XCTestCase {
    /// Живой поток: буферы идут, звук есть — не трогаем.
    func testHealthy() {
        XCTAssertEqual(MicWatch.check(running: true, sinceSample: 0.05, sinceOpen: 10, live: true, reopens: 0), .ok)
        // AirPods только открылись и отдают нули — ещё рано
        XCTAssertEqual(MicWatch.check(running: true, sinceSample: 0.05, sinceOpen: 1.7, live: false, reopens: 0), .ok)
    }

    /// Мёртвый поток после смены формата: движок «запущен», буферов нет.
    func testStalled() {
        guard case .reopen = MicWatch.check(running: true, sinceSample: 1.5, sinceOpen: 1.5, live: false, reopens: 0) else {
            return XCTFail("поток без буферов 1,5 с должен пересоздаваться")
        }
        guard case .reopen = MicWatch.check(running: true, sinceSample: 2, sinceOpen: 30, live: true, reopens: 1) else {
            return XCTFail("второй раз тоже")
        }
    }

    /// Буферы идут, но одни нули дольше, чем поднимается канал гарнитуры.
    func testZeros() {
        guard case .reopen = MicWatch.check(running: true, sinceSample: 0.05, sinceOpen: 2.5, live: false, reopens: 0) else {
            return XCTFail("нули 2,5 с — мёртвый вход")
        }
    }

    /// Поток закрылся посреди записи (переоткрытие не удалось) — открыть снова.
    func testClosed() {
        XCTAssertEqual(MicWatch.check(running: false, sinceSample: 0, sinceOpen: 0, live: false, reopens: 0), .reopen("поток закрыт"))
    }

    /// Не больше maxReopens за запись: дальше — ошибка при остановке, без бесконечного пересоздания.
    func testReopenLimit() {
        XCTAssertEqual(MicWatch.check(running: true, sinceSample: 5, sinceOpen: 5, live: false, reopens: MicWatch.maxReopens), .ok)
        XCTAssertEqual(MicWatch.check(running: false, sinceSample: 0, sinceOpen: 0, live: false, reopens: MicWatch.maxReopens), .ok)
    }

    /// Короткое случайное нажатие — молча; держал секунды, а звука нет — ошибка.
    func testLostAudio() {
        XCTAssertFalse(MicWatch.lostAudio(hold: 0.5, captured: 0, minDuration: 0.4))
        XCTAssertTrue(MicWatch.lostAudio(hold: 3.2, captured: 0, minDuration: 0.4))
        XCTAssertTrue(MicWatch.lostAudio(hold: 1.0, captured: 0.1, minDuration: 0.4))
        XCTAssertFalse(MicWatch.lostAudio(hold: 3.2, captured: 2.9, minDuration: 0.4))
    }
}
