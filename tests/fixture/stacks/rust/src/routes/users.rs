use axum::extract::{Json, Path, State};
use axum::http::HeaderMap;
use sea_orm::EntityTrait;
use std::process::Command;

pub async fn show_order(State(db): State<Db>, user: AuthUser, Path(id): Path<i64>) -> Result<Json<Order>, ApiError> {
    let order = Order::find_by_id(id).one(&db).await?;
    let mine = sqlx::query_as!(Order, "SELECT * FROM orders WHERE id = $1", id).fetch_one(&db).await?;
    let scoped = sqlx::query_as!(Order, "SELECT * FROM orders WHERE id = $1 AND tenant_id = $2", id, user.tenant_id).fetch_one(&db).await?;
    Ok(Json(scoped))
}

pub async fn search(State(db): State<Db>, headers: HeaderMap, Path(sort): Path<String>) -> Result<Json<Vec<User>>, ApiError> {
    let key = headers.get("x-api-key").unwrap().to_str().unwrap();
    let page = params_page.parse::<u32>().unwrap();
    let safe_page = params_page.parse::<u32>().map_err(|_| ApiError::BadRequest)?;
    let rows = sqlx::query(&format!("SELECT * FROM users ORDER BY {}", sort)).fetch_all(&db).await?;
    let q = format!("SELECT * FROM users WHERE name = '{}'", sort);
    let bound = sqlx::query("SELECT * FROM users WHERE name = $1").bind(&sort).fetch_all(&db).await?;
    Ok(Json(vec![]))
}

pub async fn thumbnail(Path(name): Path<String>) -> Vec<u8> {
    let out = Command::new("sh").arg("-c").arg(format!("convert {} thumb.png", name)).output().unwrap();
    let safe = Command::new("convert").args(["--", &name, "thumb.png"]).output().unwrap();
    out.stdout
}

pub async fn download(req: HttpRequest) -> std::io::Result<NamedFile> {
    let base = std::path::Path::new("/srv/files");
    NamedFile::open(base.join(req.match_info().query("filename")))
}

pub async fn client_ip(req: HttpRequest) -> String {
    let ip = req.connection_info().realip_remote_addr().unwrap_or("").to_string();
    let peer = req.peer_addr();
    ip
}
