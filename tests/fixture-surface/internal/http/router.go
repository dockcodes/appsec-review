package http

import "github.com/gin-gonic/gin"

func Routes(r *gin.Engine) {
	r.GET("/healthz", health)
	api := r.Group("/api/v1")
	api.Use(AuthRequired())
	{
		api.GET("/invoices/:id", getInvoice)
		api.POST("/invoices", createInvoice)
	}
	admin := api.Group("/admin", RequireRole("admin"))
	admin.DELETE("/users/:id", deleteUser)
	r.POST("/payments/callback", paymentCallback)
}
