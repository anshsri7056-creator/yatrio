package main

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	"yatrio/backend/internal/auth"
	"yatrio/backend/internal/config"
	"yatrio/backend/internal/database"
	"yatrio/backend/internal/favourites"
	"yatrio/backend/internal/health"
	"yatrio/backend/internal/journey"
	"yatrio/backend/internal/navigation"
	"yatrio/backend/internal/osm"
	"yatrio/backend/internal/server"
	"yatrio/backend/internal/transit"
	"yatrio/backend/internal/user"
)

func main() {
	logger := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: slog.LevelInfo}))

	cfg, err := config.Load()
	if err != nil {
		logger.Error("configuration error", "err", err)
		os.Exit(1)
	}

	ctx, stop := signal.NotifyContext(context.Background(), os.Interrupt, syscall.SIGTERM)
	defer stop()

	pool, err := database.NewPool(ctx, cfg.DatabaseURL)
	if err != nil {
		logger.Error("cloud postgres connection failed", "err", err)
		os.Exit(1)
	}
	defer pool.Close()

	if err := database.RunMigrations(ctx, pool); err != nil {
		logger.Error("database migration failed", "err", err)
		os.Exit(1)
	}

	if err := database.SeedTransitData(ctx, pool); err != nil {
		logger.Error("transit seed failed", "err", err)
		os.Exit(1)
	}

	go database.EnsureTransitDataLoaded(ctx, pool, cfg.GTFSSourcePath, logger)

	fbVerifier, err := auth.NewFirebaseVerifier(ctx, cfg.FirebaseProjectID, cfg.FirebaseCredentialsJSON)
	if err != nil {
		logger.Error("firebase verifier init failed", "err", err)
		os.Exit(1)
	}

	// Feature repositories & services
	userSvc := user.NewService(user.NewPostgresRepository(pool))
	jwtMgr := auth.NewJWTManager(cfg.JWTSecret, cfg.JWTAccessTTL, cfg.JWTRefreshTTL)
	authSvc := auth.NewService(fbVerifier, jwtMgr, userSvc)
	transitSvc := transit.NewService(transit.NewPostgresRepository(pool))
	journeySvc := journey.NewService(journey.NewPostgresRepository(pool), transitSvc)
	osmSvc := osm.NewService(osm.NewClient(cfg.OSMNominatimURL, cfg.OSMOverpassURL, cfg.OSMUserAgent))
	favSvc := favourites.NewService(favourites.NewPostgresRepository(pool))
	favStopSvc := favourites.NewStopService(favourites.NewPostgresStopRepository(pool))
	navSvc := navigation.NewService(navigation.NewPostgresRepository(pool))

	// Feature handlers
	healthH := health.NewHandler(pool)
	authH := auth.NewHandler(authSvc)
	userH := user.NewHandler(userSvc)
	transitH := transit.NewHandler(transitSvc)
	journeyH := journey.NewHandler(journeySvc)
	osmH := osm.NewHandler(osmSvc)
	favH := favourites.NewHandler(favSvc)
	favStopH := favourites.NewStopHandler(favStopSvc)
	navH := navigation.NewHandler(navSvc)

	h := server.NewRouter(server.RouterDeps{
		Logger:                logger,
		RequireAuth:           auth.RequireAuth(authSvc),
		HealthCheck:           healthH.Check,
		AuthFirebase:          authH.LoginWithFirebase,
		AuthRefresh:           authH.Refresh,
		ListCities:            transitH.ListCities,
		SearchStops:           transitH.SearchStops,
		NearbyStops:           transitH.NearbyStops,
		GetStop:               transitH.GetStop,
		GetRoutes:             transitH.GetRoutes,
		GetRoute:              transitH.GetRoute,
		GetRouteStatus:        transitH.GetRouteStatus,
		GetRouteSchedule:      transitH.GetRouteSchedule,
		OSMSearchPlaces:       osmH.SearchPlaces,
		OSMNearbyStops:        osmH.NearbyStops,
		UserMe:                userH.Me,
		UserUpdatePreferences: userH.UpdatePreferences,
		UserGetFavourites:     userH.GetFavourites,
		UserAddFavStop:        userH.AddFavouriteStop,
		UserRemoveFavStop:     userH.RemoveFavouriteStop,
		UserAddFavRoute:       userH.AddFavouriteRoute,
		UserRemoveFavRoute:    userH.RemoveFavouriteRoute,
		JourneyList:           journeyH.List,
		JourneyStart:          journeyH.Start,
		JourneyComplete:       journeyH.Complete,
		FavRouteCreate:        favH.Create,
		FavRouteList:          favH.List,
		FavRouteGet:           favH.Get,
		FavRouteUpdate:        favH.Update,
		FavRouteDelete:        favH.Delete,
		FavStopList:           favStopH.List,
		FavStopCreate:         favStopH.Create,
		FavStopDelete:         favStopH.Delete,
		NavStart:              navH.Start,
		NavGet:                navH.Get,
		NavUpdate:             navH.Update,
		NavEnd:                navH.End,
	})

	srv := &http.Server{
		Addr:              ":" + cfg.Port,
		Handler:           h,
		ReadHeaderTimeout: 10 * time.Second,
		ReadTimeout:       15 * time.Second,
		WriteTimeout:      15 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	go func() {
		logger.Info("yatrio backend listening", "port", cfg.Port)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			logger.Error("server error", "err", err)
			os.Exit(1)
		}
	}()

	<-ctx.Done()
	logger.Info("shutting down server")

	shutdownCtx, cancel := context.WithTimeout(context.Background(), 10*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutdownCtx); err != nil {
		logger.Error("graceful shutdown failed", "err", err)
	}
}
