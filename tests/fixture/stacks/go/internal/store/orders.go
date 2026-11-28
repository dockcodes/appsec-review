package store

import (
	"database/sql"
	"fmt"

	"gorm.io/gorm"
)

func FindByName(db *sql.DB, name string) (*sql.Rows, error) {
	q := fmt.Sprintf("SELECT * FROM users WHERE name = '%s'", name)
	_ = q
	db.Query("SELECT * FROM users WHERE name = '" + name + "'")
	db.Exec("DELETE FROM sessions WHERE token = " + name)
	limit := fmt.Sprintf("SELECT * FROM users LIMIT %d", 10)
	_ = limit
	return db.Query("SELECT * FROM users WHERE name = $1", name)
}

func Search(g *gorm.DB, term string, out *[]Product) {
	g.Where(fmt.Sprintf("name LIKE '%%%s%%'", term)).Find(out)
	g.Where("name = '" + term + "'").Find(out)
	g.Where("name LIKE ?", "%"+term+"%").Find(out)
	msg := fmt.Sprintf("user '%s' not found", term)
	_ = msg
}
