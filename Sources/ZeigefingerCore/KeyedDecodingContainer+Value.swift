extension KeyedDecodingContainer {
    func value<Value: Decodable>(_ key: Key, default defaultValue: Value) -> Value {
        (try? decodeIfPresent(Value.self, forKey: key)) ?? defaultValue
    }
}
