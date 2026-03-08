use crate::input::Action;

/// High-level lifecycle state for the application.
#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum AppState {
    Initializing,
    Running,
    Paused,
    Exiting,
}

/// Root application state machine coordinating input, compute, and render.
#[derive(Debug)]
pub struct App {
    pub state: AppState,
    pub should_quit: bool,
}

impl Default for App {
    fn default() -> Self {
        Self::new()
    }
}

impl App {
    /// Creates a new application with default startup state.
    pub fn new() -> Self {
        Self {
            state: AppState::Initializing,
            should_quit: false,
        }
    }

    /// Advances application state by one tick.
    pub fn tick(&mut self) {
        // TODO: Advance simulation timers and background tasks.
        todo!("Worker 19: implement App::tick")
    }

    /// Applies a mapped user action to the application state machine.
    pub fn handle_event(&mut self, action: Action) {
        match action {
            Action::Quit => {
                self.should_quit = true;
                self.state = AppState::Exiting;
            }
            _ => {
                // TODO: Implement action transitions and side effects.
                todo!("Worker 19: implement App::handle_event")
            }
        }
    }
}
