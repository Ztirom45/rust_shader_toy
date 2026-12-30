use std::sync::mpsc::Sender;
use std::thread;
use std::thread::JoinHandle;
use eframe::App;
use eframe::egui;
use eframe::EventLoopBuilderHook;
use winit::platform::wayland::EventLoopBuilderExtWayland;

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


struct SliderData{
    name:String,
    value: f32,
    min_value: f32,
    max_value: f32,
}

pub struct SlidersData{
    sliders:Vec<SliderData>,
}

pub struct SlidersMessage {
    pub values: Vec<f32>,
}

impl SlidersMessage{
    fn update(&mut self,new: &mut SlidersMessage){
        self.values.clear();
        self.values.append(&mut new.values);
    }
}

impl SlidersData{
    fn new() -> Self{
        SlidersData{
            sliders:vec![SliderData{name:String::from("test"),value:0.,min_value:0.0,max_value:1.0}],
        }
    }
    fn get_sliders_data(&self) -> SlidersMessage{
        SlidersMessage{
            values:self.sliders.iter().map(|slider|slider.value).collect()
        }
    }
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
