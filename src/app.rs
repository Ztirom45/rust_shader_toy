use std::sync::mpsc::Sender;
use std::{
  ffi::CString,
  sync::mpsc::Receiver, 
  time::Instant
};

use std::thread;
use std::thread::JoinHandle;


use beryllium::{init::InitFlags, video::GlWindow, *};


use ogl33::*;
use crate::shader::*;
use crate::sliders::*;

//Warning: left_button and right button updates are not implemented yet
pub struct MouseState{
  pub x:i32,
  pub y:i32,
  pub left_button:bool,
  pub right_button:bool,
}

pub struct UniformLocations{
  pub i_resolution_location:i32,
  pub i_time_location:i32,
  pub i_mouse_location:i32,
}

pub struct UniformSlider{
  pub location:i32,
  pub data:SliderData,
}

impl UniformSlider{
  pub fn find_location(&mut self,shader_program:u32){
    unsafe{  
      self.location = glGetUniformLocation(
          shader_program,
          CString::new(self.data.name.as_str()).unwrap().as_ptr() as *const i8
      );
      if self.location<0{
          println!("error: couldn't find {} uniform. maybe not used\n",self.data.name);
      }
    }
  }
}

pub struct UniformSliders{
  sliders:Vec<UniformSlider>,
  shader_program:u32,
}

impl UniformSliders{

  pub fn set_sliders(&mut self,new:SlidersData){
    self.sliders.clear();
    for slider in new.sliders{
      let mut uniform_slider = UniformSlider{
         data:slider,
         location:0,
      };
      uniform_slider.find_location(self.shader_program);
      self.sliders.push(uniform_slider);
    }
  }

  pub fn send_sliders(&mut self, tx:&Sender<SlidersData>){
    tx.send(
      self.to_sliders_data()
    ).unwrap();
  }

  pub fn to_sliders_data(&mut self) -> SlidersData{
    SlidersData{
      sliders:self.sliders.iter().map(|uniform_slider|uniform_slider.data.clone()).collect(),
    }
  }
  pub fn update_from_message(&mut self, slider_message:&SlidersMessage){
    for (index,value) in slider_message.values.iter().enumerate(){
      self.sliders[index].data.value = *value;
    }
  }

  fn update_uniforms(&mut self, rx:&Receiver<SlidersMessage>){
    let mut latest = None;
    while let Ok(p) = rx.try_recv() {
      latest = Some(p);
    }
    if let Some(p) = latest {
        self.update_from_message(&p);
        //print out message contant for debuging TODO rm later
        for (index,value) in p.values.iter().enumerate(){
          print!("{} ", value);
	  if self.sliders[index].location>=0{
	    unsafe{  
              glUniform1f(
                self.sliders[index].location,
                value.clone()
              );
            }
	  }
        }
        println!("");


    }
  }
}

pub struct App{
  pub rx:Receiver<SlidersMessage>,
  pub tx:Sender<SlidersData>,
  pub sdl:Sdl,
  pub win:GlWindow,
  pub shader_program:u32,
  pub start_time:Instant,
  pub is_running:bool,
  pub i_mouse:MouseState,
  pub uniform_locations:UniformLocations,
  pub last_tick:f32, //for fps calc
  pub uniform_sliders:UniformSliders,
}


impl App{
  pub fn new(rx:Receiver<SlidersMessage>,tx:Sender<SlidersData>) -> Self{
    let sdl = Sdl::init(InitFlags::EVERYTHING);

    sdl.set_gl_context_major_version(3).unwrap();
    sdl.set_gl_context_major_version(3).unwrap();
    sdl.set_gl_profile(video::GlProfile::Core).unwrap();

    let win_args = video::CreateWinArgs {
        title: "test",
        width: 800,
        height: 600,
        allow_high_dpi: true,
        borderless: false,
        resizable: true,
      };

    let win = sdl
      .create_gl_window(win_args)
      .expect("couldn't make a window and context");
    /*unsafe{  
      ogl33::glEnable(ogl33::GL_TEXTURE_2D);
    }*/
    let shader_program:u32;
    let shader_sliders:SlidersData;
    unsafe{ 
      load_gl_with(|f_name| win.get_proc_address(f_name.cast()));

      glClearColor(0.2, 0.3, 0.3, 1.0);

      let mut vao = 0;
      glGenVertexArrays(1, &mut vao);
      assert_ne!(vao, 0);
      glBindVertexArray(vao);
      glEnableVertexAttribArray(0);

      let shader_program_info = make_shader();
      shader_sliders = shader_program_info.sliders;
      shader_program = shader_program_info.shader_program;
    }

    // get uniform locations:
    let mut uniform_locations = UniformLocations { 
      i_resolution_location:0, 
      i_time_location:0, 
      i_mouse_location:0 
    };
    unsafe{
        uniform_locations.i_resolution_location = glGetUniformLocation(
        shader_program,
        CString::new("iResolution").unwrap().as_ptr() as *const i8
        );
	if uniform_locations.i_resolution_location<0{
	    println!("error: couldn't find iResolution uniform. maybe not used\n");
	}
       
        uniform_locations.i_time_location = glGetUniformLocation(
        shader_program,
        CString::new("iTime").unwrap().as_ptr() as *const i8
        );
        
	if uniform_locations.i_time_location<0{
		println!("error: couldn't find iTime uniform. maybe unused\n");
	}

        uniform_locations.i_mouse_location = glGetUniformLocation(
        shader_program,
        CString::new("iMouse").unwrap().as_ptr() as *const i8
        );
        
	if uniform_locations.i_mouse_location<0{
		println!("error: couldn't find iMouse uniform. maybe unused\n");
	}


    }
    
    let mut uniform_sliders = UniformSliders{
      sliders:vec![],
      shader_program,
    };
    uniform_sliders.set_sliders(shader_sliders);
    uniform_sliders.send_sliders(&tx);

    //let shader = Shader::new(&win);
    return Self{
      rx,
      tx,
      sdl,
      win,
      shader_program,
      start_time:Instant::now(),
      is_running:true,
      i_mouse:MouseState { x: 0, y: 0, left_button: false, right_button: false },
      uniform_locations,
      last_tick:0.0,
      uniform_sliders,
    };
  }

  pub fn update_uniforms(&mut self){
        //update iResolution
        
        let i_resolution = self.win.get_window_size();
        unsafe{ 
        load_gl_with(|f_name| self.win.get_proc_address(f_name as *const u8));
        glViewport(0, 0, i_resolution.0*2, i_resolution.1*2);
        

	if self.uniform_locations.i_resolution_location>=0{
		glUniform2f(self.uniform_locations.i_resolution_location,i_resolution.0 as f32,i_resolution.1 as f32);
	}        
        //update iTime
        let i_time:f32 = self.start_time.elapsed().as_secs_f32();

	if self.uniform_locations.i_time_location>=0{
		glUniform1f(self.uniform_locations.i_time_location,i_time);
	}

        //update iMouse
	if self.uniform_locations.i_mouse_location>=0{
		glUniform4f(
                  self.uniform_locations.i_mouse_location,
                  self.i_mouse.x as f32,
                  self.i_mouse.y as f32,
                  self.i_mouse.left_button as i32 as f32,
                  self.i_mouse.right_button as i32 as f32
                );
	}
        }

        //update sliders:
        self.uniform_sliders.update_uniforms(&self.rx);

   
  }
  pub fn pre_draw(&mut self){
    unsafe {
      load_gl_with(|f_name| self.win.get_proc_address(f_name as *const u8));
      //glClearColor(0.2, 0.3, 0.3, 1.0);
      glClear(GL_COLOR_BUFFER_BIT);
    }

  }/*
  pub unsafe fn  print_cstring(&self,data: *const u8){//just for debugging realy buggy don't use
    println!("{}",std::str::from_utf8_unchecked(std::slice::from_raw_parts(data, 40)));
  }
  pub fn get_info(&self){//just for debugging realy buggy don't use
    unsafe{
      load_gl_with(|f_name| self.win.get_proc_address(f_name as *const u8));
      self.print_cstring(glGetString(GL_VENDOR));
      self.print_cstring(glGetString(GL_RENDERER));
      self.print_cstring(glGetString(GL_VERSION));
      self.print_cstring(glGetString(GL_SHADING_LANGUAGE_VERSION));
    }		
  }*/
  pub fn draw(&mut self){
    unsafe{
      glDrawArrays(GL_TRIANGLE_STRIP, 0, 4);
    }
  }

  pub fn handle_events(&mut self){
      while let Some(event) = self.sdl.poll_events() {
        match event {
            (events::Event::Quit, _) => self.is_running = false,
            (events::Event::MouseMotion{
              win_id: _, 
              mouse_id: _, 
              button_state: _,
              x_win,
              y_win, 
              x_delta: _, 
              y_delta: _ }, _) => {
                self.i_mouse.x = x_win;
                self.i_mouse.y = y_win;
              
              },
            _ => (),
        }
      }

      //let x = events.mouse_state().x1();
  }

  pub fn print_fps(&mut self){
    let now:f32 = self.start_time.elapsed().as_secs_f32();
    println!("{}",1./(now-self.last_tick));
    self.last_tick = now;
  }

  pub fn update(&mut self){ 
    self.handle_events();
    self.update_uniforms();

    self.pre_draw();
    self.draw();
    self.win.swap_window();
    //removed for debuging TODO add later
    //self.print_fps();
    
  }

  pub fn run(&mut self){
    while self.is_running{
      self.update();
    }
  self.clear(); 
  }
  pub fn clear(&mut self){
    //self.shader.clear(&self.win);
  }
}

pub fn get_opengl_handler(rx:Receiver<SlidersMessage>,tx:Sender<SlidersData>) -> JoinHandle<()>{
  thread::spawn(||{
    let mut app:App = App::new(rx,tx
    );
    app.run();
  })
}

