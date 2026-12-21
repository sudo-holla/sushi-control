import Foundation

@main struct InsightsTests {
    static func main() {
        let sample = EngineInsights(["prefix_cache_tiers":["hits":["hot":9,"ssd":4],"evictions":["ssd":3]],
                                     "speculative":["mtp":["accepted":6,"drafted":8,"rounds":4]]])
        precondition(sample.acceptance == 0.75 && sample.perRound == 1.5)
        precondition(sample.tier("hits","hot") == 9 && sample.tier("evictions","ssd") == 3)
        precondition(EngineInsights([:]).acceptance == nil && EngineInsights.number(true) == nil)
        for draft in [0,3] {
            precondition(EngineInsights(["speculative":["mtp":["accepted":4,"drafted":draft]]]).acceptance == nil)
        }
        let room = EngineInsights.headroom(used:90000,limit:131072,reserve:32768)
        precondition(room?.remaining == 41072 && room?.untilCompaction == 8304)
        precondition(EngineInsights.headroom(used:400,limit:200,reserve:10)?.untilCompaction == 0)
        precondition(EngineInsights.headroom(used:0,limit:0,reserve:0) == nil)
        precondition(ClientActivity(["client":"pi","active":true,"elapsed_seconds":2])?.client == "Pi")
        precondition(ClientActivity(["client":"private detail","active":false,"elapsed_seconds":0])?.client == "Unknown")
        precondition(ReleaseVersion.isNewer("v0.10.0",than:"0.2.0") == true)
        precondition(ReleaseVersion.isNewer("v0.2.0",than:"0.2.0") == false)
        precondition(ReleaseVersion.isNewer("v1.0.0-beta",than:"0.2.0") == nil)
        precondition(ReleaseVersion.parts("1..2") == nil)
        print("Insights passed: cache, MTP, context, client labels and release ordering")
    }
}
