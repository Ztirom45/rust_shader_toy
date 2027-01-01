use std::sync::mpsc::Receiver;
use std::sync::mpsc::Sender;
use std::thread;
use std::thread::JoinHandle;
use eframe::App;
use eframe::egui;
use eframe::EventLoopBuilderHook;
use winit::platform::wayland::EventLoopBuilderExtWayland;

use crate::sliders::*;

pub fn get_gui_handler(rx:Receiver<SlidersData>, tx:Sender<SlidersMessage>) -> JoinHandle<()>{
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
            rx,
            slider_data:SlidersData::new()};
        eframe::run_simple_native("Shader Settings", native_options, move |ctx, _frame| {
            app.update(ctx, _frame);
        })
        .expect("failed to run app");
    })

}

struct UiApp {
    tx:Sender<SlidersMessage>,
    rx:Receiver<SlidersData>,
    slider_data:SlidersData,
}

impl eframe::App for UiApp {
    fn update(&mut self, ctx: &egui::Context, _frame: &mut eframe::Frame) {
        egui::CentralPanel::default().show(ctx, |ui| {
            self.recieve_new_sliders();
            
            for slider in self.slider_data.sliders.iter_mut(){
                ui.add(egui::Slider::new(&mut slider.value, slider.min_value ..=slider.max_value).text(slider.name.clone()));
            }
            
            self.tx.send(
                self.slider_data.get_sliders_data()
            ).unwrap();
        });
    }
}

impl UiApp{
    fn recieve_new_sliders(&mut self){
        let mut latest = None;
        while let Ok(p) = self.rx.try_recv() {
          latest = Some(p);
        }
        if let Some(mut p) = latest {
            //print out message contant for debuging TODO rm later
            self.slider_data.sliders.clear();
            self.slider_data.sliders.append(&mut p.sliders);
            for slider in &self.slider_data.sliders{
              print!("ui recieved {} ", slider.name);
              }
            }
            println!("");

        }
}
