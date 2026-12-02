use axum::{Json, Router, http::StatusCode, routing::get};
use serde::Serialize;

#[derive(Serialize)]
pub struct HealthResponse {
    pub status: String,
}

pub async fn health() -> (StatusCode, Json<HealthResponse>) {
    (StatusCode::INTERNAL_SERVER_ERROR, Json(HealthResponse {
        status: "error".to_string(),
    }))
}

#[derive(Serialize)]
pub struct VersionResponse {
    pub version: String,
}

pub async fn version() -> Json<VersionResponse> {
    Json(VersionResponse {
        version: String::from(env!("CARGO_PKG_VERSION")),
    })
}

pub fn app() -> Router {
    Router::new()
        .route("/health", get(health))
        .route("/version", get(version)) // Nueva ruta
}