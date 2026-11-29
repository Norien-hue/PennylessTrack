use rustapi_rs::prelude::*;
use pennyless_track::health; // Importas el handler público

#[tokio::main]
async fn main() -> Result<(), Box<dyn std::error::Error + Send + Sync>> {
    RustApi::new()
        .route("/health", get(health)) // Montas tu propio handler
        .run("127.0.0.1:3000")
        .await
}