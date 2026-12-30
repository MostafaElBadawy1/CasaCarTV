import Foundation
import Testing
@testable import CarStreamTV

@Suite("Xtream catalog mapper")
struct XtreamCatalogMapperTests {
    private let mapper = XtreamCatalogMapper(profile: Sample.profile(), password: "p/w")

    @Test("builds channels from messy server data and drops duplicates")
    func channels() throws {
        let json = #"[{"stream_id":"7","name":"BBC","category_id":2},{"stream_id":7,"name":"Copy"},{"stream_id":8,"name":" "}]"#
        let dtos = try JSONDecoder().decode([XtreamLiveStreamDTO].self, from: Data(json.utf8))
        let channels = mapper.liveChannels(dtos, categories: [MediaCategory(id: "2", name: "News", kind: .live)])
        #expect(channels.map(\.title) == ["BBC", "Channel 8"])
        #expect(channels.first?.categoryName == "News")
        #expect(channels.first?.streamURL.absoluteString == "http://example.test:8080/live/user%20name/p%2Fw/7.m3u8")
    }

    @Test("names blank categories and drops repeats")
    func categories() throws {
        let json = #"[{"category_id":"1","category_name":""},{"category_id":1,"category_name":"Again"}]"#
        let dtos = try JSONDecoder().decode([XtreamCategoryDTO].self, from: Data(json.utf8))
        #expect(mapper.categories(dtos, kind: .live, unnamed: "Other").map(\.name) == ["Other"])
    }
}
