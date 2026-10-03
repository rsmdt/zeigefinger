import Darwin

enum SystemPointer {
    private typealias VisibilityFunction = @convention(c) () -> Int32

    private static let visibilityFunction: VisibilityFunction? = dlsym(dlopen(nil, RTLD_NOW), "CGCursorIsVisible")
        .map { unsafeBitCast($0, to: VisibilityFunction.self) }

    static var isHidden: Bool? {
        visibilityFunction.map { $0() == 0 }
    }
}
