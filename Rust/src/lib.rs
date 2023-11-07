uniffi::include_scaffolding!("c2pa-sign");

#[derive(Debug, thiserror::Error)]
pub enum C2PAError {
    #[error("First error")]
    FirstError{err: String},
}

pub fn sign_c2pa_zip(zip_data: Vec<u8>) -> Result<Vec<u8>, C2PAError> {
    Ok(proofmode::sign_c2pa_zip(zip_data))
}

pub fn sign_c2pa_image(image_data: Vec<u8>, json_data: Vec<u8>) -> Result<Vec<u8>, C2PAError> {
    Ok(proofmode::sign_c2pa_image(image_data, json_data))
}
