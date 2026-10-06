import Testing
@testable import ZeigefingerCore

@Test func cameraStates() {
    #expect(PermissionState.camera(isAuthorized: true, isUndetermined: false) == .allowed)
    #expect(PermissionState.camera(isAuthorized: false, isUndetermined: true) == .notAsked)
    #expect(PermissionState.camera(isAuthorized: false, isUndetermined: false) == .denied)
}

@Test func screenRecordingIsAllowedWheneverGranted() {
    #expect(
        PermissionState.screenRecording(isGranted: true, wasRequested: false, wasRequestedThisLaunch: false) == .allowed
    )
    #expect(
        PermissionState.screenRecording(isGranted: true, wasRequested: true, wasRequestedThisLaunch: true) == .allowed)
}

@Test func screenRecordingNeverRequestedIsNotAsked() {
    #expect(
        PermissionState.screenRecording(isGranted: false, wasRequested: false, wasRequestedThisLaunch: false)
            == .notAsked)
}

@Test func screenRecordingRequestedThisLaunchNeedsRelaunch() {
    #expect(
        PermissionState.screenRecording(isGranted: false, wasRequested: true, wasRequestedThisLaunch: true)
            == .relaunchNeeded)
}

@Test func screenRecordingRequestedEarlierButNotGrantedIsDenied() {
    #expect(
        PermissionState.screenRecording(isGranted: false, wasRequested: true, wasRequestedThisLaunch: false) == .denied)
}

@Test func accessibilityStates() {
    #expect(PermissionState.accessibility(isTrusted: true, wasRequested: false) == .allowed)
    #expect(PermissionState.accessibility(isTrusted: true, wasRequested: true) == .allowed)
    #expect(PermissionState.accessibility(isTrusted: false, wasRequested: false) == .notAsked)
    #expect(PermissionState.accessibility(isTrusted: false, wasRequested: true) == .denied)
}
