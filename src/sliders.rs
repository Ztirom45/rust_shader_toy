use ogl33::*;
use std::env;
use std::fs;

#[derive(Clone)]
pub struct SliderData{
    pub name:String,
    pub value: f32,
    pub min_value: f32,
    pub max_value: f32,
}

pub struct SlidersData{
    pub sliders:Vec<SliderData>,
}

pub struct SlidersMessage {
    pub values: Vec<f32>,
}

impl SlidersMessage{
    pub fn update(&mut self,new: &mut SlidersMessage){
        self.values.clear();
        self.values.append(&mut new.values);
    }
}

impl SlidersData{
    pub fn new() -> Self{
        SlidersData{
            sliders:vec![SliderData{name:String::from("test"),value:0.,min_value:0.0,max_value:1.0}],
        }
    }
    pub fn get_sliders_data(&self) -> SlidersMessage{
        SlidersMessage{
            values:self.sliders.iter().map(|slider|slider.value).collect()
        }
    }
}

const PREDEFINED_UNIFORMS:[&str;3] = [
  "iResolution",
  "iTime",
  "iMouse",
];

pub fn shader_code_remove_command(shader_code:&mut String){
  loop{
    let start_index;
    let end_index;

    match shader_code.find("//"){
      Some(start_index_some) => {
        start_index = start_index_some;
        end_index = shader_code[start_index..].find("\n").unwrap() + start_index;
      }
      None => match shader_code.find("/*"){
        Some(start_index_some) => {
          start_index = start_index_some;
          end_index = shader_code[start_index..].find("*/").unwrap() + start_index+2;
        }
        None => {
          return;
        }
      }
    }
    shader_code.replace_range(start_index..end_index,"");
  }
}

pub fn find_sliders(shader_code_reference:&String) -> SlidersData{
  /*
  use a copy of the shader code and not a mutable borrow, so no commands are removed
  => the shader code in the compiler is the same
  => error messages have the right line number
  */

  //remove commands:
  let mut shader_code = shader_code_reference.clone();
  shader_code_remove_command(&mut shader_code);
  

  let mut slider_data = SlidersData { sliders: Vec::new() };
  
  loop{
    let start_index;
    let end_index;
    let string_peace;
    //find uniforms:
    match shader_code.find("uniform"){
      Some(start_index_some) => {
        start_index = start_index_some;
          string_peace =  shader_code[start_index..].to_string();
          end_index = string_peace.find(";").unwrap() + start_index;
      },
      None => {
        for slider in &slider_data.sliders{
          println!("{}",slider.name);
        }
        return slider_data;
      }
    };
    let mut uniform_code_line =string_peace[..end_index-start_index].to_string();
    match slider_data_from_uniform_code_line(&mut uniform_code_line){
      Some(d)=>slider_data.sliders.push(d),

      None => (),
    }

    shader_code.replace_range(start_index..end_index,"");
  }
 
}

pub fn slider_data_from_uniform_code_line(code_line:&mut String)->Option<SliderData>{
  code_line.replace_range(0..7, "");//remove the "uniform "
  let mut split_obj = code_line.trim().split(" ");
  let uniform_type = split_obj.next().unwrap();
  let uniform_name = split_obj.next().unwrap();
  if PREDEFINED_UNIFORMS.contains(&uniform_name){
    return None;
  }
  if uniform_type != "float"{
    println!("Error: costume slider {0} must have type float, but {1} was given. Therefore {0} will be ignored",uniform_name,uniform_type);
  }
  Some(
    SliderData {
      name: uniform_name.to_string(),
      value: 0.0, 
      min_value: -1., 
      max_value: 1. 
    }
  )
}
