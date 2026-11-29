use axum::{
    body::Body,
    http::{Request, StatusCode},
};
use http_body_util::BodyExt;
use tower::ServiceExt;
use pennyless_track::app;

#[tokio::test]
async fn test_version_endpoint() {
    let app = app();

    let response = app
        .oneshot(Request::get("/version").body(Body::empty()).unwrap())
        .await
        .unwrap();

    assert_eq!(response.status(), StatusCode::OK);

    let body = response.into_body().collect().await.unwrap().to_bytes();
    let body: serde_json::Value = serde_json::from_slice(&body).unwrap();

    let version = body["version"].as_str().expect("La respuesta debe tener un campo 'version'");
    // Verifica el formato x.y.z (semver básico)
    assert_eq!(
        version.split('.').count(),
        3,
        "La versión debe tener el formato x.y.z"
    );
    assert!(
        version.chars().all(|c| c.is_ascii_digit() || c == '.'),
        "Solo se permiten dígitos y puntos"
    );
}