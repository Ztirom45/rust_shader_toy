mod app;
mod shader;
mod ui;

use crate::app::*;
use crate::ui::*;
use std::sync::mpsc;

fn main() {
  let (tx, rx) = mpsc::channel::<SlidersMessage>();

  get_opengl_handler(rx);
  get_gui_handler(tx).join().unwrap();

}
