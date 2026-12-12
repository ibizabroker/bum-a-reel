enum PanelEvent: Sendable {
    case toggle
    case dismiss
    case animationEnded
}

enum PanelPhase: Equatable, Sendable {
    case closed, opening, open, closing

    func on(_ event: PanelEvent) -> PanelPhase {
        switch (self, event) {
        case (.closed, .toggle), (.closing, .toggle): .opening
        case (.opening, .toggle), (.open, .toggle): .closing
        case (.opening, .dismiss), (.open, .dismiss): .closing
        case (.opening, .animationEnded): .open
        case (.closing, .animationEnded): .closed
        default: self
        }
    }
}
