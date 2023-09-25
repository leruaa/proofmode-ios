
use uniffi_bindgen::bindings::TargetLanguage;

fn main() {
   let udl_file = "./src/c2pa-sign.udl";
   let out_dir = "./bindings/";
   uniffi_build::generate_scaffolding(udl_file).unwrap();
   uniffi_bindgen::generate_bindings(udl_file.into(), 
        None, 
        vec![TargetLanguage::Swift], 
        Some(out_dir.into()), 
        None, 
        true).unwrap();
}
