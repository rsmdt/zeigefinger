public enum PermissionState: Equatable, Sendable {
    case notAsked
    case allowed
    case denied
    case relaunchNeeded

    public static func camera(isAuthorized: Bool, isUndetermined: Bool) -> PermissionState {
        if isAuthorized { return .allowed }
        return isUndetermined ? .notAsked : .denied
    }

    public static func accessibility(isTrusted: Bool, wasRequested: Bool) -> PermissionState {
        if isTrusted { return .allowed }
        return wasRequested ? .denied : .notAsked
    }

    public static func screenRecording(isGranted: Bool, wasRequested: Bool, wasRequestedThisLaunch: Bool)
        -> PermissionState
    {
        if isGranted { return .allowed }
        if wasRequestedThisLaunch { return .relaunchNeeded }
        return wasRequested ? .denied : .notAsked
    }
}
