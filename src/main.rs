mod app;
mod shader;
mod ui;
mod sliders;

use crate::app::*;
use crate::ui::*;
use crate::sliders::*;

use std::sync::mpsc;


fn main() {
  let (tx_ui_ogl, rx_ui_ogl) = mpsc::channel::<SlidersMessage>();
  let (tx_ogl_ui, rx_ogl_ui) = mpsc::channel::<SlidersData>();

  get_opengl_handler(rx_ui_ogl,tx_ogl_ui);
  get_gui_handler(rx_ogl_ui,tx_ui_ogl).join().unwrap();

}
