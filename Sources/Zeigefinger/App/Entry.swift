import SwiftUI

@main
enum Entry {
    static func main() {
        if CommandLine.arguments.dropFirst().first == AssistantRelay.argument {
            AssistantRelay.run()
        }
        ZeigefingerApp.main()
    }
}
