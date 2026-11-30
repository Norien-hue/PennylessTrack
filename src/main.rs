use pennyless_track::app;

#[tokio::main]
async fn main() {
    let listener = tokio::net::TcpListener::bind("0.0.0.0:3000")
        .await
        .unwrap();
    println!("Servidor escuchando en http://0.0.0.0:3000");
    axum::serve(listener, app()).await.unwrap();
}