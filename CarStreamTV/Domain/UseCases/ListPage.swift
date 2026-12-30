/// One screen's worth of a long list, since CarPlay limits how many rows a list may show.
struct ListPage<Element> {
    let items: [Element]
    let remaining: Int

    init(_ all: [Element], page: Int, size: Int) {
        let size = max(1, size)
        let start = max(0, page) * size
        items = Array(all.dropFirst(start).prefix(size))
        remaining = max(0, all.count - start - items.count)
    }
}
