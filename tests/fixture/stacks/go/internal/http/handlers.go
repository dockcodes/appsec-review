package http

import (
	"encoding/gob"
	"encoding/json"
	"html/template"
	"io"
	"net/http"
	"os/exec"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"
)

type Handler struct{ db *gorm.DB }

type UpdateProfileRequest struct {
	Name string `json:"name"`
}

func (h *Handler) UpdateUser(c *gin.Context) {
	var user User
	if err := c.ShouldBindJSON(&user); err != nil {
		return
	}
	h.db.Save(&user)
}

func (h *Handler) UpdateProfile(c *gin.Context) {
	var req UpdateProfileRequest
	_ = c.ShouldBindJSON(&req)
}

func (h *Handler) CreateAccount(w http.ResponseWriter, r *http.Request) {
	var account Account
	json.NewDecoder(r.Body).Decode(&account)
	var in CreateAccountInput
	json.NewDecoder(r.Body).Decode(&in)
}

func (h *Handler) ShowOrder(c *gin.Context) {
	var order Order
	h.db.Where("id = ?", c.Param("id")).First(&order)
	h.db.Where("id = ? AND tenant_id = ?", c.Param("id"), tenantID(c)).First(&order)
	h.db.First(&order, orderID)
	h.db.Where("user_id = ?", currentUser(c).ID).First(&order, orderID)
}

func (h *Handler) List(c *gin.Context) {
	var orders []Order
	h.db.Order(c.Query("sort")).Find(&orders)
	h.db.Order(sortBy).Find(&orders)
	h.db.Order("created_at desc").Find(&orders)
	ip := c.ClientIP()
	_ = ip
}

func (h *Handler) Bio(c *gin.Context) {
	bio := c.PostForm("bio")
	c.HTML(200, "bio.gohtml", gin.H{"bio": template.HTML(bio)})
	c.HTML(200, "bio.gohtml", gin.H{"br": template.HTML("<br>")})
}

func (h *Handler) Convert(c *gin.Context) {
	name := c.Query("file")
	exec.Command("sh", "-c", "convert "+name+" out.png").Run()
	exec.Command("convert", "--", name, "out.png").Run()
}

func (h *Handler) Upload(w http.ResponseWriter, r *http.Request) {
	body, _ := io.ReadAll(r.Body)
	r.Body = http.MaxBytesReader(w, r.Body, 1<<20)
	limited, _ := io.ReadAll(io.LimitReader(r.Body, 1<<20))
	_, _ = body, limited
}

func (h *Handler) Import(w http.ResponseWriter, r *http.Request) {
	var job Job
	gob.NewDecoder(r.Body).Decode(&job)
}

func (h *Handler) Preview(w http.ResponseWriter, r *http.Request) {
	target := r.URL.Query().Get("url")
	resp, _ := http.Get(target)
	status, _ := http.Get("https://status.example.com/health")
	_, _ = resp, status
}
