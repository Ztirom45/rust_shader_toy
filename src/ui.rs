use std::sync::mpsc::Sender;
use std::thread;
use std::thread::JoinHandle;
use eframe::App;
use eframe::egui;
use eframe::EventLoopBuilderHook;
use winit::platform::wayland::EventLoopBuilderExtWayland;

use crate::sliders::*;

pub fn get_gui_handler(tx:Sender<SlidersMessage>) -> JoinHandle<()>{
  thread::spawn(move || {
        let event_loop_builder: Option<EventLoopBuilderHook> = Some(Box::new(|b| {
            b.with_any_thread(true);
        }));
        let native_options = eframe::NativeOptions {
            event_loop_builder,
            ..Default::default()
        };
        
        let mut app = UiApp {
            tx,
            slider_data:SlidersData::new()};
        eframe::run_simple_native("Shader Settings", native_options, move |ctx, _frame| {
            app.update(ctx, _frame);
        })
        .expect("failed to run app");
    })

}

struct UiApp {
    tx:Sender<SlidersMessage>,
    slider_data:SlidersData,
}

impl eframe::App for UiApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        egui::CentralPanel::default().show(ctx, |ui| {
            for slider in self.slider_data.sliders.iter_mut(){
                ui.add(egui::Slider::new(&mut slider.value, slider.min_value ..=slider.max_value).text(slider.name.clone()));
            }
            
            // only send on change, so the queue stays empty
            self.tx.send(
                self.slider_data.get_sliders_data()
            ).unwrap();
        });
    }
}
