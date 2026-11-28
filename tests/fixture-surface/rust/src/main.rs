use axum::{routing::{get, post}, Router};

#[get("/legacy/{id}")]
async fn legacy(path: web::Path<u32>, user: AuthUser) -> impl Responder {
    HttpResponse::Ok()
}

fn app() -> Router {
    Router::new()
        .route("/api/notes/:id", get(show_note).delete(delete_note))
        .route("/api/notes", post(create_note))
}
