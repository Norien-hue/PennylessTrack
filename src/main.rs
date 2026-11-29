use pennyless_track::app;

#[tokio::main]
async fn main() {
    let listener = tokio::net::TcpListener::bind("127.0.0.1:3000")
        .await
        .unwrap();
    println!("Servidor escuchando en http://127.0.0.1:3000");
    axum::serve(listener, app()).await.unwrap();
}