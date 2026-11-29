use rustapi_rs::prelude::*;

#[rustapi_rs::get("/health")]
pub async fn health() -> &'static str {
    r#"{"status":"ok"}"#
}