package main

import (
	"context"
	"flag"
	"log/slog"
	"os"
	"strings"
	"time"

	"yatrio/backend/internal/database"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: slog.LevelInfo}))
	dir := flag.String("dir", `c:\Users\VIPUL KUMAR\Projects\yatrio\data`, "Path to extracted Delhi GTFS staticData directory")
	zipPath := flag.String("zip", "", "Path to Delhi GTFS staticData.zip archive (overrides -dir when set)")
	flag.Parse()

	databaseURL := strings.TrimSpace(os.Getenv("DATABASE_URL"))
	if databaseURL == "" {
		logger.Error("DATABASE_URL is required")
		os.Exit(1)
	}

	ctx, cancel := context.WithTimeout(context.Background(), 15*time.Minute)
	defer cancel()

	pool, err := database.NewPool(ctx, databaseURL)
	if err != nil {
		logger.Error("cloud postgres connection failed", "err", err)
		os.Exit(1)
	}
	defer pool.Close()

	if err := database.RunMigrations(ctx, pool); err != nil {
		logger.Error("migrations failed", "err", err)
		os.Exit(1)
	}

	var stops, routes int
	if strings.TrimSpace(*zipPath) != "" {
		stops, routes, err = database.ImportGTFSZipToPostgres(ctx, pool, strings.TrimSpace(*zipPath))
	} else {
		stops, routes, err = database.ImportGTFSDirToPostgres(ctx, pool, *dir)
	}
	if err != nil {
		logger.Error("gtfs import failed", "err", err)
		os.Exit(1)
	}

	logger.Info("delhi gtfs import complete", "stops_upserted", stops, "routes_upserted", routes)
}
