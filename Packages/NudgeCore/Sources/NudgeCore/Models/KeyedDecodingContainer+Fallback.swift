extension KeyedDecodingContainer {
    /// Decodes a value, falling back to `defaultValue` when the key is missing or the stored value is invalid.
    /// Keeps persisted preferences forward- and backward-compatible: one bad field never resets the rest.
    func decode<Value: Decodable>(_ type: Value.Type = Value.self, forKey key: Key, default defaultValue: Value) -> Value {
        (try? decodeIfPresent(type, forKey: key)) ?? defaultValue
    }
}
