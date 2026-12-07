package redis

import (
	"context"
	"encoding/json"
	"errors"
	"slices"
	"time"

	"github.com/go-redis/redis/v8"
)

const StageFeedTTL = 24 * time.Hour
const stageFeedPrefix = servicePrefix + "indexes.stage_feed:"

// StageFeed keeps the selection order. The position in the array is the position in the feed.
func (c *Client) StageFeed(ctx context.Context, session string, exhausted []uint, sample func([]uint) ([]uint, error)) ([]uint, error) {
	key := stageFeedPrefix + session
	for attempt := 0; attempt < 5; attempt++ {
		var stages []uint
		err := c.client.Watch(ctx, func(tx *redis.Tx) error {
			raw, err := tx.Get(ctx, key).Bytes()
			switch {
			case err == nil:
				if err := json.Unmarshal(raw, &stages); err != nil {
					return err
				}
				if len(stages) > 0 && (len(exhausted) == 0 || !slices.Equal(stages, exhausted)) {
					return nil
				}
			case !errors.Is(err, redis.Nil):
				return err
			}

			stages, err = sample(stages)
			if err != nil {
				return err
			}
			raw, err = json.Marshal(stages)
			if err != nil {
				return err
			}
			_, err = tx.TxPipelined(ctx, func(pipe redis.Pipeliner) error {
				pipe.Set(ctx, key, raw, StageFeedTTL)
				return nil
			})
			return err
		}, key)
		if !errors.Is(err, redis.TxFailedErr) {
			return stages, err
		}
	}
	return nil, redis.TxFailedErr
}
