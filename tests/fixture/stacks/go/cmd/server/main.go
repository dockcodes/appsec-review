package main

import (
	"log"
	"net/http"
	_ "net/http/pprof"
	"time"

	"github.com/gin-contrib/cors"
	"github.com/gin-gonic/gin"
)

func main() {
	r := gin.Default()
	r.Use(cors.New(cors.Config{AllowAllOrigins: true}))
	r.Use(cors.New(cors.Config{AllowOrigins: []string{"https://app.example.com"}}))
	r.Use(cors.Default())
	r.SetTrustedProxies([]string{"10.0.0.0/8"})

	api := r.Group("/api", requireAuth())
	api.GET("/orders/:id", showOrder)
	r.POST("/export", exportAll)

	srv := &http.Server{Addr: ":8443", Handler: r, ReadHeaderTimeout: 5 * time.Second}
	go srv.ListenAndServe()
	legacy := &http.Server{Addr: ":8081", Handler: r}
	go legacy.ListenAndServe()
	go r.Run(":8082")
	log.Fatal(http.ListenAndServe(":8080", nil))
}
