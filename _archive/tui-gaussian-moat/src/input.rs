use crossterm::event::{Event, KeyCode, KeyEvent, KeyEventKind};

/// Semantic actions generated from terminal input events.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum Action {
    Quit,
    TogglePause,
    Step,
    IncreaseScale,
    DecreaseScale,
    Redraw,
}

/// Maps a key event to a high-level action.
pub fn map_key_event(key: KeyEvent) -> Option<Action> {
    if key.kind != KeyEventKind::Press {
        return None;
    }

    match key.code {
        KeyCode::Char('q') | KeyCode::Esc => Some(Action::Quit),
        KeyCode::Char(' ') => Some(Action::TogglePause),
        KeyCode::Char('n') => Some(Action::Step),
        KeyCode::Char('+') | KeyCode::Char('=') => Some(Action::IncreaseScale),
        KeyCode::Char('-') => Some(Action::DecreaseScale),
        _ => None,
    }
}

/// Converts raw terminal events into optional application actions.
pub fn map_event(event: Event) -> Option<Action> {
    match event {
        Event::Key(key) => map_key_event(key),
        Event::Resize(_, _) => Some(Action::Redraw),
        _ => None,
    }
}
