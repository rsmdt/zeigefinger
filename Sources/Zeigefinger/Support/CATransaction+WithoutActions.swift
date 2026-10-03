import QuartzCore

extension CATransaction {
    static func withoutActions<Result>(_ body: () throws -> Result) rethrows -> Result {
        begin()
        setDisableActions(true)
        defer { commit() }
        return try body()
    }
}
