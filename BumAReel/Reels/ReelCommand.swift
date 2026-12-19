enum ReelCommand: Hashable, Sendable {
    case next
    case previous
    case togglePlay
    case pause
    case resume
    case toggleMute
    case setMuted(Bool)
    case beginWheelGesture
    case setKeys(FeedKeys)

    var javaScript: String {
        switch self {
        case .next: "window.bumAReel?.next()"
        case .previous: "window.bumAReel?.previous()"
        case .togglePlay: "window.bumAReel?.togglePlay()"
        case .pause: "window.bumAReel?.pause()"
        case .resume: "window.bumAReel?.resume()"
        case .toggleMute: "window.bumAReel?.toggleMute()"
        case .setMuted(let muted): "window.bumAReel?.setMuted(\(muted))"
        case .beginWheelGesture: "window.bumAReel?.beginWheelGesture()"
        case .setKeys(let keys): "window.bumAReel?.setKeys(\(keys.json))"
        }
    }
}
