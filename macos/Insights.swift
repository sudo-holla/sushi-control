import Foundation
import CoreFoundation

struct EngineInsights {
    let tiers:[String:Any]
    let mtp:[String:Any]
    init(_ metrics:[String:Any]) {
        tiers = metrics["prefix_cache_tiers"] as? [String:Any] ?? [:]
        mtp = (metrics["speculative"] as? [String:Any])?["mtp"] as? [String:Any] ?? [:]
    }
    static func number(_ raw:Any?) -> Double? {
        guard let value = raw as? NSNumber, CFGetTypeID(value) != CFBooleanGetTypeID(),
              value.doubleValue.isFinite, value.doubleValue >= 0 else { return nil }
        return value.doubleValue
    }
    func tier(_ metric:String,_ key:String) -> Double? {
        Self.number((tiers[metric] as? [String:Any])?[key])
    }
    var accepted:Double? { Self.number(mtp["accepted"]) }
    var drafted:Double? { Self.number(mtp["drafted"]) }
    var acceptance:Double? {
        guard let accepted, let drafted, drafted > 0, accepted <= drafted else { return nil }
        return accepted / drafted
    }
    var perRound:Double? {
        guard let accepted, acceptance != nil, let rounds = Self.number(mtp["rounds"]), rounds > 0 else { return nil }
        return accepted / rounds
    }
    static func headroom(used:Double,limit:Double,reserve:Int) -> (remaining:Double,untilCompaction:Double)? {
        guard used.isFinite, limit.isFinite, used >= 0, limit > 0, reserve >= 0 else { return nil }
        let remaining = max(0,limit - used)
        return (remaining,max(0,remaining - Double(reserve)))
    }
    static func client(_ raw:Any?) -> String? {
        guard let name = raw as? String else { return nil }
        return ["Pi","Hermes","OpenCode","Qwen Code","Sushi Control","Claude Code","Codex","Aider"].first {
            $0.caseInsensitiveCompare(name) == .orderedSame
        }
    }
}

struct ClientActivity:Equatable {
    let client:String
    let active:Bool
    let seconds:Double
    init?(_ value:[String:Any]) {
        guard let live = value["active"] as? Bool, let elapsed = EngineInsights.number(value["elapsed_seconds"]) else { return nil }
        client = EngineInsights.client(value["client"]) ?? "Unknown"
        active = live
        seconds = elapsed
    }
}

enum ReleaseVersion {
    static func parts(_ text:String) -> [Int]? {
        let value = text.hasPrefix("v") ? String(text.dropFirst()) : text
        let fields = value.split(separator:".",omittingEmptySubsequences:false)
        guard fields.count == 3, fields.allSatisfy({ !$0.isEmpty && $0.allSatisfy { $0.isASCII && $0.isNumber } }) else { return nil }
        let result = fields.compactMap { Int($0) }
        return result.count == 3 ? result : nil
    }
    static func isNewer(_ candidate:String,than current:String) -> Bool? {
        guard let next = parts(candidate), let installed = parts(current) else { return nil }
        return installed.lexicographicallyPrecedes(next)
    }
}
