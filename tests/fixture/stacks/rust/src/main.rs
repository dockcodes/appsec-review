use axum::{extract::DefaultBodyLimit, middleware, routing::get, Router};
use tower_http::cors::{AllowOrigin, CorsLayer};

#[tokio::main]
async fn main() {
    let cors = CorsLayer::very_permissive();
    let strict = CorsLayer::new().allow_origin(AllowOrigin::exact("https://app.example.com".parse().unwrap()));
    let app = Router::new()
        .route("/api/orders/:id", get(routes::users::show_order))
        .route_layer(middleware::from_fn(require_auth))
        .layer(cors)
        .layer(strict)
        .layer(DefaultBodyLimit::disable())
        .layer(DefaultBodyLimit::max(1024 * 1024));
    let http = reqwest::Client::builder().danger_accept_invalid_certs(true).build().unwrap();
    let pinned = reqwest::Client::builder().timeout(std::time::Duration::from_secs(10)).build().unwrap();
    let key = Key::from(b"0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef");
    let session_layer = SessionManagerLayer::new(store).with_secure(false);
}
