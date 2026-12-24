public struct OfficialUpdateMessages: Sendable {
    public var title: String
    public var upToDate: String
    public var availableFormat: String
    public var failed: String

    public init(title: String, upToDate: String, availableFormat: String, failed: String) {
        self.title = title
        self.upToDate = upToDate
        self.availableFormat = availableFormat
        self.failed = failed
    }
}
