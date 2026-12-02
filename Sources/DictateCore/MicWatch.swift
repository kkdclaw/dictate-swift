import Foundation

/// Сторож микрофона: поток «запущен», а звука в приложение не идёт.
///
/// Так бывает с Bluetooth-гарнитурой: первое открытие после простоя переводит AirPods из A2DP в HFP (24 кГц),
/// формат входа меняется на ходу, и движок, переоткрытый со старым форматом, стартует без ошибки, но буферов
/// не отдаёт (или отдаёт одни нули). Раньше такое нажатие пропадало молча, а тёплый микрофон держал мёртвый поток
/// ещё минуту — повторные нажатия пропадали тоже. Сторож во время записи замечает тишину потока и пересоздаёт его,
/// а запись без звука при долгом нажатии заканчивается сигналом ошибки, а не тишиной.
public enum MicWatch {
    /// Столько секунд нет ни одного нового отсчёта — поток мёртв (живой отдаёт буфер каждые ~45 мс).
    public static let stallSec = 1.5
    /// Столько секунд с открытия вход отдаёт только нули — мёртв (AirPods поднимают канал до 1,7 с).
    public static let zerosSec = 2.5
    /// Сколько раз за одну запись пересоздавать поток; дальше — ошибка при остановке.
    public static let maxReopens = 2
    /// Нажатие короче — случайное: запись без звука отбрасывается молча, как раньше.
    public static let accidentalHold = 1.0

    public enum Verdict: Equatable {
        case ok
        case reopen(String)
    }

    /// Решение на очередном тике во время записи.
    /// - sinceSample: секунд с последнего отсчёта (отсчётов ещё не было — с начала записи или открытия потока);
    /// - sinceOpen: секунд с открытия потока; live: вход уже отдал ненулевой звук; reopens: сколько раз уже пересоздавали.
    public static func check(running: Bool, sinceSample: Double, sinceOpen: Double, live: Bool, reopens: Int) -> Verdict {
        guard reopens < maxReopens else { return .ok }
        if !running { return .reopen("поток закрыт") }
        if sinceSample >= stallSec { return .reopen(String(format: "нет звука %.1f с", sinceSample)) }
        if !live && sinceOpen >= zerosSec { return .reopen(String(format: "%.1f с одни нули", sinceOpen)) }
        return .ok
    }

    /// Запись короче minDuration, а клавишу держали долго — микрофон не дал звука (ошибка, а не случайное нажатие).
    public static func lostAudio(hold: Double, captured: Double, minDuration: Double) -> Bool {
        captured < minDuration && hold >= accidentalHold
    }
}
