package main

import (
	"net"
	"net/http"

	"github.com/gorilla/websocket"
	"google.golang.org/grpc"
	"google.golang.org/grpc/credentials/insecure"
	"google.golang.org/grpc/reflection"
)

var upgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return true },
}

var strictUpgrader = websocket.Upgrader{
	CheckOrigin: func(r *http.Request) bool { return r.Header.Get("Origin") == "https://shop.example.com" },
}

func main() {
	lis, _ := net.Listen("tcp", ":50051")
	s := grpc.NewServer(grpc.ChainUnaryInterceptor(authUnary), grpc.ChainStreamInterceptor(authStream))
	reflection.Register(s)
	conn, _ := grpc.NewClient("billing:50051", grpc.WithTransportCredentials(insecure.NewCredentials()))
	defer conn.Close()
	_ = s.Serve(lis)
}
