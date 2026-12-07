package handler

import (
	"crypto/rand"
	"encoding/hex"
	"errors"
	"net/http"
	"slices"
	"strings"

	"github.com/gin-gonic/gin"
	"gorm.io/gorm"

	"tco-backend/internal/app/ds"
	"tco-backend/internal/app/redis"
)

const stageFeedCookie = "tco_stage_feed"
const stageFeedSize = 100

func (h *Handler) stageFeed(ctx *gin.Context, exhausted []uint, current uint) ([]uint, error) {
	session := ctx.GetString(stageFeedCookie)
	if session == "" {
		session, _ = ctx.Cookie(stageFeedCookie)
	}
	if _, err := hex.DecodeString(session); err != nil || len(session) != 32 {
		key := make([]byte, 16)
		if _, err := rand.Read(key); err != nil {
			return nil, err
		}
		session = hex.EncodeToString(key)
		ctx.Set(stageFeedCookie, session)
		secure := ctx.Request.TLS != nil || strings.EqualFold(ctx.GetHeader("X-Forwarded-Proto"), "https")
		ctx.SetSameSite(http.SameSiteLaxMode)
		ctx.SetCookie(stageFeedCookie, session, int(redis.StageFeedTTL.Seconds()), "/api", "", secure, true)
	}
	return h.Redis.StageFeed(ctx.Request.Context(), session, exhausted, func(previous []uint) ([]uint, error) {
		stages, err := h.Repository.RandomPublishedStageIDs(previous, stageFeedSize)
		if len(stages) > 1 && stages[0] == current {
			stages[0], stages[1] = stages[1], stages[0]
		}
		return stages, err
	})
}

func (h *Handler) stageFromFeed(ctx *gin.Context, engineerID, id uint, next bool) (ds.LifeCycleStageWithStats, int, error) {
	if id != 0 && !next {
		stage, err := h.Repository.GetFeedLifeCycleStage(engineerID, id)
		if err != nil {
			return stage, 0, err
		}
		stages, err := h.stageFeed(ctx, nil, 0)
		return stage, slices.Index(stages, id) + 1, err
	}

	stages, err := h.stageFeed(ctx, nil, 0)
	if err != nil {
		return ds.LifeCycleStageWithStats{}, 0, err
	}
	start := slices.Index(stages, id) + 1
	for batch := 0; batch < 2; batch++ {
		for i := start; i < len(stages); i++ {
			stage, err := h.Repository.GetFeedLifeCycleStage(engineerID, stages[i])
			if !errors.Is(err, gorm.ErrRecordNotFound) {
				return stage, i + 1, err
			}
		}
		if batch == 0 && len(stages) > 0 {
			stages, err = h.stageFeed(ctx, stages, id)
			if err != nil {
				return ds.LifeCycleStageWithStats{}, 0, err
			}
			start = 0
		}
	}
	return ds.LifeCycleStageWithStats{}, 0, gorm.ErrRecordNotFound
}
