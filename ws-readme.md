# WebSocket API Documentation

## Connection

Connect to the WebSocket server at:
```
ws://localhost:12001
```

All messages use a custom JSON protocol.

---

## Request Methods

The WebSocket supports three methods:

| Method | Description |
|--------|-------------|
| `subscribe` | Subscribe to one or more topics |
| `unsubscribe` | Unsubscribe from a specific topic |
| `post` | Place or cancel orders |

---

## Subscription Format

All subscriptions use the same request format:

```json
{
  "method": "subscribe",
  "subscription": [
    { "type": "<subscription_type>", ...params }
  ]
}
```

**Response:**
```json
{
  "type": "subscriptionResponse",
  "topics": ["ticker.BTC-USD", "trades.BTC-USD", "account.9J8T..."]
}
```

You receive back an array of topic strings (one per subscription). Use these topic strings to unsubscribe later.

---

## Unsubscribe

To stop receiving updates for a specific subscription:

```json
{
  "method": "unsubscribe",
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Response:**
```json
{
  "type": "unsubscribeResponse",
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

---

## Available Subscriptions


### 1. Ticker Subscription

Subscribe to market statistics for a specific symbol.

**Subscribe:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "ticker",
      "symbol": "BTC-USD"
    }
  ]
}
```

**Response:**
```json
{
  "type": "ticker",
  "data": {
    "ticker": {
      "symbol": "BTC-USD",
      "priceChange": 2777.5,
      "priceChangePercent": 2.77,
      "lastPrice": 102777.5,
      "highPrice": 103500.0,
      "lowPrice": 101000.0,
      "volume": 1234.56,
      "quoteVolume": 126543210.0,
      "markPrice": 102780.0,
      "oraclePrice": 102775.0,
      "openInterest": 5432.1,
      "fundingRate": 0.0001,
      "regime": 1,
      "regimeDt": 93,
      "regimeVol": 0.35,
      "regimeMv": 0.02,
      "fairBookPx": 102779.0,
      "fairVol": 0.28,
      "fairBias": 0.001,
      "timestamp": 1704067200000000000
    }
  },
  "topic": "ticker.BTC-USD"
}
```

**Ticker Fields:**
- `priceChange`: Absolute price change over 24h
- `priceChangePercent`: Percentage price change over 24h
- `lastPrice`: Last traded price
- `highPrice`: 24h high
- `lowPrice`: 24h low
- `volume`: 24h base asset volume
- `quoteVolume`: 24h quote asset volume
- `markPrice`: Current fair/mark price
- `oraclePrice`: Oracle-reported price
- `openInterest`: Total open interest
- `fundingRate`: Current funding rate
- `regime`: Market regime indicator (-1, 0, 1)
- `regimeDt`: Regime duration in 10s intervals
- `regimeVol`: Regime-adjusted volatility
- `regimeMv`: Regime mean value
- `fairBookPx`: Fair price derived from order book
- `fairVol`: Fair volatility estimate
- `fairBias`: Fair price bias
- `timestamp`: Timestamp (nanoseconds)

---

### 2. L2 Delta Subscription

Subscribe to real-time incremental order book changes (deltas only).

**Subscribe:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "l2Delta",
      "symbol": "BTC-USD"
    }
  ]
}
```

**Parameters:**
- `symbol` (String): Market symbol (required)

**Response (Real-time delta updates):**
```json
{
  "type": "l2Delta",
  "data": {
    "book": {
      "updateType": "delta",
      "symbol": "BTC-USD",
      "levels": [
        [{"px": 102777.0, "sz": 2.0, "n": 0}],
        []
      ],
      "timestamp": 1699564800000
    }
  },
  "topic": "l2delta.BTC-USD"
}
```

**Delta Update Fields:**
- `updateType`: Always `"delta"` for L2 delta subscriptions
- `symbol`: Market symbol
- `levels`: Array with exactly 2 elements `[bids, asks]`
  - **Index 0 (bids)**: Array of bid levels (highest to lowest)
  - **Index 1 (asks)**: Array of ask levels (lowest to highest)
  - **Note**: For each delta update, only ONE side will have levels (the other will be an empty array `[]`)
  - Each level contains:
    - `px`: Price level
    - `sz`: Size at this price level
    - `n`: Number of orders (always `0` for deltas)

**Example - Bid Side Delta:**
```json
{
  "type": "l2Delta",
  "data": {
    "book": {
      "updateType": "delta",
      "symbol": "BTC-USD",
      "levels": [
        [{"px": 102777.0, "sz": 2.0, "n": 0}],
        []
      ],
      "timestamp": 1699564800000
    }
  },
  "topic": "l2delta.BTC-USD"
}
```

**Example - Ask Side Delta:**
```json
{
  "type": "l2Delta",
  "data": {
    "book": {
      "updateType": "delta",
      "symbol": "BTC-USD",
      "levels": [
        [],
        [{"px": 102780.0, "sz": 1.5, "n": 0}]
      ],
      "timestamp": 1699564800000
    }
  },
  "topic": "l2delta.BTC-USD"
}
```

**Update Frequency:** Real-time - On every price level change

**Initial Snapshot:** On subscription, you receive the latest cached book state (if available), then receive delta updates as they occur.

---

### 3. L2 Snapshot Subscription

Subscribe to periodic full order book snapshots with optional filtering.

**Subscribe (basic):**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "l2Snapshot",
      "symbol": "BTC-USD"
    }
  ]
}
```

**Subscribe with top 10 levels:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "l2Snapshot",
      "symbol": "BTC-USD",
      "nlevels": 10
    }
  ]
}
```

**Subscribe with $0.5 aggregation:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "l2Snapshot",
      "symbol": "BTC-USD",
      "aggregation": 0.5
    }
  ]
}
```

**Subscribe with top 10 levels and $1 aggregation:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "l2Snapshot",
      "symbol": "BTC-USD",
      "nlevels": 10,
      "aggregation": 1.0
    }
  ]
}
```

**Response:**
```json
{
  "type": "l2Snapshot",
  "data": {
    "book": {
      "updateType": "snapshot",
      "symbol": "BTC-USD",
      "levels": [
        [
          {"px": 102777.0, "sz": 1.5, "n": 3},
          {"px": 102776.5, "sz": 2.3, "n": 5},
          {"px": 102776.0, "sz": 0.8, "n": 2}
        ],
        [
          {"px": 102780.0, "sz": 2.0, "n": 4},
          {"px": 102780.5, "sz": 1.2, "n": 3},
          {"px": 102781.0, "sz": 1.8, "n": 2}
        ]
      ],
      "timestamp": 1699564800000
    }
  },
  "topic": "l2snapshot.BTC-USD"
}
```

**Behavior Notes:**
- Initial snapshot is sent immediately only if a cached book is available.
- If cache is empty, the stream waits for the next periodic `MDDepth` snapshot.
- Periodic updates run every ~200ms and apply `nlevels`/`aggregation` per subscription.

---

### 4. Trades Subscription

Subscribe to real-time trade executions (fills) for a specific symbol.

**Subscribe:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "trades",
      "symbol": "BTC-USD"
    }
  ]
}
```

**Parameters:**
- `symbol` (String): Market symbol

**Response (Real-time trade updates):**
```json
{
  "type": "trades",
  "data": {
    "trades": [
      {
        "s": "BTC-USD",
        "px": 102500.0,
        "sz": 0.15,
        "time": 1699564800000,
        "side": true,
        "maker": "9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt",
        "taker": "5Am6JkEHAjYG1itNWRMGpQrxvY8AaqkXCo1TZvenqVux"
      }
    ]
  },
  "topic": "trades.BTC-USD"
}
```

**Trade Fields:**
- `s`: Symbol (market)
- `px`: Price (execution price)
- `sz`: Size (amount traded)
- `time`: Timestamp (milliseconds)
- `side`: true if taker bought, false if taker sold
- `maker`: Maker public key (base58)
- `taker`: Taker public key (base58)
- `reason`: Fill reason (optional, only present if not a normal trade, e.g., "liquidation", "adl")
- `liq`: Liquidation flag (optional, only present if true)

**Update Frequency:** Real-time (< 1ms) - On every trade execution

**Note:** This subscription is stateless. No initial snapshot is sent - you only receive trades that occur after subscription. All subscribers to the same symbol receive the same trades.

---

### 5. Risk Metrics Subscription

Subscribe to risk metrics for a specific symbol. Risk metrics include lambda curves for margin calculations and asset correlations.

**Subscribe:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "risk",
      "symbol": "BTC-USD"
    }
  ]
}
```

**Parameters:**
- `symbol` (String): Market symbol

**Initial Response (cached value if available):**
```json
{
  "type": "risk",
  "data": {
    "risk": {
      "symbol": "BTC-USD",
      "timestamp": 1699564800000,
      "regime": 1,
      "leverage": [1.0, 2.0, 3.0, 4.0, 5.0, 10.0, 15.0, 20.0, 25.0, 30.0, 35.0, 40.0, 45.0, 50.0],
      "notionals": [50000.0, 100000.0, 250000.0, 500000.0, 1000000.0, 5000000.0, 10000000.0],
      "buy": [
        [
          { "mmrO": 0.01, "mmrE": 0.008, "p": 0.9987 },
          { "mmrO": 0.015, "mmrE": 0.012, "p": 0.9987 }
        ],
        [
          { "mmrO": 0.012, "mmrE": 0.0095, "p": 0.9987 },
          { "mmrO": 0.018, "mmrE": 0.0145, "p": 0.9987 }
        ]
      ],
      "sell": [
        [
          { "mmrO": 0.01, "mmrE": 0.008, "p": 0.9987 },
          { "mmrO": 0.015, "mmrE": 0.012, "p": 0.9987 }
        ],
        [
          { "mmrO": 0.012, "mmrE": 0.0095, "p": 0.9987 },
          { "mmrO": 0.018, "mmrE": 0.0145, "p": 0.9987 }
        ]
      ],
      "corrs": [
        ["BTC:ETH", 0.7099833416646828],
        ["BTC:SOL", 0.7295520206661339],
        ["ETH:SOL", 0.7198669330795061]
      ]
    }
  },
  "topic": "risk.BTC-USD"
}
```

**Risk Metrics Fields:**
- `symbol`: Market symbol
- `timestamp`: Timestamp in milliseconds
- `regime`: Risk regime index (-12 to 12)
- `leverage`: Array of leverage knot points [1.0, 2.0, ..., 50.0]
- `notionals`: Array of notional knot points [50000, 100000, ..., 100000000]
- `buy`: 2D array of risk points `[notional_idx][leverage_idx]` for buy side
- `sell`: 2D array of risk points `[notional_idx][leverage_idx]` for sell side
- `buy/sell` point fields:
  - `mmrO`: start-of-regime maintenance margin ratio
  - `mmrE`: end-of-regime maintenance margin ratio
  - `p`: probability of remaining in the regime
- `corrs`: Array of [pair, correlation] tuples (e.g., `[["BTC:ETH", 0.71]]`)

**Surface Indexing:**
To get the risk point for a specific notional and leverage: `buy[notional_idx][leverage_idx]`
- First find the notional bracket in `notionals` array
- Then find the leverage bracket in `leverage` array
- Use interpolation between surrounding grid points if needed

**Update Frequency:** Event-driven - only updates when asset risk changes (not every tick)

**Note:** Risk metrics are cached. On subscription, you receive the latest cached value immediately (if available), then receive updates as they occur.

---

### 6. Frontend Context Subscription

Subscribe to aggregated market context for all symbols. Provides a lightweight summary of key metrics for frontend dashboards.

**Subscribe:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "frontendContext"
    }
  ]
}
```

**Parameters:** None

**Response:**
```json
{
  "type": "frontendContext",
  "data": {
    "ctx": [
      {
        "symbol": "BTC-USD",
        "volume": 1234.56,
        "funding": 0.0001,
        "oi": 5432.1,
        "lastPrice": 102777.5,
        "priceChange": 2777.5,
        "priceChangePercent": 2.77
      },
      {
        "symbol": "ETH-USD",
        "volume": 5678.90,
        "funding": 0.00015,
        "oi": 12345.6,
        "lastPrice": 3500.0,
        "priceChange": 150.0,
        "priceChangePercent": 4.48
      }
    ]
  },
  "topic": "frontendContext"
}
```

**Context Entry Fields:**
- `symbol`: Market symbol
- `volume`: 24h trading volume (base currency)
- `funding`: Current funding rate
- `oi`: Open interest (base currency)
- `lastPrice`: Last traded price
- `priceChange`: 24h price change (absolute)
- `priceChangePercent`: 24h price change (percentage)

**Update Frequency:** Every 2 seconds

**Note:** Data is aggregated from all active tickers. On subscription, you receive the latest cached values immediately (if available), then receive updates every 2 seconds.

---

### 8. Candle Subscription

Subscribe to OHLCV candlestick data for charting.

**Subscribe:**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "candle",
      "symbol": "BTC-USD",
      "interval": "1m"
    }
  ]
}
```

**Parameters:**
- `symbol` (String): Market symbol
- `interval` (String): Timeframe (10s, 1m, 3m, 5m, 15m, 30m, 1h, 2h, 4h, 6h, 8h, 12h, 1d, 3d, 1w, 1M)

**Initial Response (up to 5000 historical candles):**
```json
{
  "type": "candle",
  "data": {
    "candles": [
      {
        "t": 1699564800000,
        "T": 1699564860000,
        "o": 102000.0,
        "h": 102100.0,
        "l": 101900.0,
        "c": 101950.0,
        "v": 1.6,
        "n": 3
      }
    ]
  },
  "topic": "candle.BTC-USD.1m"
}
```

**Real-time Updates:**
```json
{
  "type": "candle",
  "data": {
    "candles": [
      {
        "t": 1699564860000,
        "T": 1699564920000,
        "o": 101950.0,
        "h": 102050.0,
        "l": 101900.0,
        "c": 102020.0,
        "v": 2.1,
        "n": 5
      }
    ]
  },
  "topic": "candle.BTC-USD.1m"
}
```

---

### 9. Account Subscription

Subscribe to real-time account updates including positions, orders, margin, and comprehensive risk metrics.

**Subscribe (Single Account):**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "account",
      "user": "9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
    }
  ]
}
```

**Subscribe (Multiple Accounts - Batched):**
```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "account",
      "user": [
        "9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt",
        "5Am6JkEHAjYG1itNWRMGpQrxvY8AaqkXCo1TZvenqVux",
        "ABC123..."
      ]
    }
  ]
}
```

**Parameters:**
- `user` (String or Array of Strings): User's public key(s) in base58 format
  - Single account: `"user": "9J8T..."`
  - Multiple accounts: `"user": ["9J8T...", "5Am6...", "ABC..."]`

**Response (Multiple Accounts):**
```json
{
  "type": "subscriptionResponse",
  "topics": [
    "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt",
    "account.5Am6JkEHAjYG1itNWRMGpQrxvY8AaqkXCo1TZvenqVux",
    "account.ABC123..."
  ]
}
```

You will receive separate account updates for each subscribed account on their respective topic channels.

**Initial Response (Unified Snapshot):**

On subscription, you receive a single unified `AccountSnapshot` message with complete account state:

```json
{
  "type": "account",
  "data": {
    "type": "accountSnapshot",
    "margin": {
      "totalBalance": 100000.0,
      "availableBalance": 95000.0,
      "marginUsed": 5000.0,
      "notional": 50000.0,
      "realizedPnl": 1234.5,
      "unrealizedPnl": 567.8,
      "fees": 12.34,
      "funding": 5.67
    },
    "positions": [
      {
        "symbol": "BTC-USD",
        "size": 0.5,
        "price": 100000.0,
        "fairPrice": 101000.0,
        "notional": 50500.0,
        "realizedPnl": 500.0,
        "unrealizedPnl": 500.0,
        "leverage": 5.0,
        "liquidationPrice": 95000.0,
        "fees": 10.0,
        "funding": 2.5,
        "maintenanceMargin": 1000.0,
        "lambda": 0.05,
        "riskAllocation": 5000.0,
        "allocMargin": 2500.0
      }
    ],
    "openOrders": [
      {
        "symbol": "BTC-USD",
        "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
        "price": 102000.0,
        "originalSize": 0.1,
        "size": 0.1,
        "filledSize": 0.0,
        "vwap": 0.0,
        "isBuy": true,
        "maker": true,
        "reduceOnly": false,
        "tif": "gtc",
        "status": "placed",
        "timestamp": 1763316177219383423
      }
    ],
    "leverageSettings": [
      {
        "symbol": "BTC-USD",
        "leverage": 5.0
      },
      {
        "symbol": "ETH-USD",
        "leverage": 3.0
      }
    ]
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Account Snapshot Fields:**

- `margin`: Account-level margin and PnL information
  - `totalBalance`: Total margin balance
  - `availableBalance`: Available margin (total - maintenance margin)
  - `marginUsed`: Maintenance margin used
  - `notional`: Total notional value of all positions
  - `realizedPnl`: Realized profit/loss
  - `unrealizedPnl`: Unrealized profit/loss
  - `fees`: Total fees paid
  - `funding`: Total funding paid/received

- `positions`: Array of open positions with full risk metrics
  - `symbol`: Market symbol
  - `size`: Position size (positive for long, negative for short)
  - `price`: Volume-weighted average price (entry price)
  - `fairPrice`: Current fair/mark price
  - `notional`: Notional value (size × fair_price)
  - `realizedPnl`: Realized profit/loss for this position
  - `unrealizedPnl`: Unrealized profit/loss for this position
  - `leverage`: Position leverage
  - `liquidationPrice`: Liquidation price
  - `fees`: Fees paid for this position
  - `funding`: Funding paid/received for this position
  - `maintenanceMargin`: Maintenance margin required for this position
  - `lambda`: Lambda value (risk parameter)
  - `riskAllocation`: Risk allocation (C_i)
  - `allocMargin`: Allocated margin for this position

- `openOrders`: Array of resting orders (included in initial snapshot only)
  - `symbol`: Market symbol
  - `orderId`: Order ID (base58, use for cancellation)
  - `price`: Order price
  - `originalSize`: Original order size
  - `size`: Current remaining size
  - `filledSize`: Filled size
  - `vwap`: Volume-weighted average fill price (0 if no fills)
  - `isBuy`: true for buy orders, false for sell orders
  - `maker`: true if order is maker (resting on book)
  - `reduceOnly`: true if reduce-only order
  - `tif`: Time in force (`gtc`, `ioc`, `postOnly`)
  - `status`: Order status (`placed`, `working`, etc.)
  - `timestamp`: Order placement time (nanoseconds)

- `leverageSettings`: Array of leverage settings per symbol (included in initial snapshot only)
  - `symbol`: Market symbol
  - `leverage`: Maximum leverage setting for that symbol (1.0 to 50.0)

**Real-time Delta Updates:**

After the initial snapshot, you receive delta updates for changes:

**Margin Update:**
```json
{
  "type": "account",
  "data": {
    "type": "marginUpdate",
    "totalBalance": 100500.0,
    "availableBalance": 95500.0,
    "marginUsed": 5000.0,
    "notional": 50500.0,
    "realizedPnl": 1234.5,
    "unrealizedPnl": 567.8,
    "fees": 12.34,
    "funding": 5.67
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Position Update:**
```json
{
  "type": "account",
  "data": {
    "type": "positionUpdate",
    "symbol": "BTC-USD",
    "size": 0.5,
    "price": 100000.0,
    "realizedPnl": 500.0,
    "unrealizedPnl": 500.0,
    "leverage": 5.0,
    "liquidationPrice": 95000.0,
    "fairPrice": 101000.0,
    "notional": 50500.0,
    "fees": 10.0,
    "funding": 2.5,
    "maintenanceMargin": 1000.0,
    "lambda": 0.05,
    "riskAllocation": 5000.0,
    "allocMargin": 2500.0
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Order Update (Comprehensive Order State):**

All order state changes are now delivered via `orderUpdate` messages with full state information:

```json
{
  "type": "account",
  "data": {
    "type": "orderUpdate",
    "status": "placed",
    "symbol": "BTC-USD",
    "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
    "price": 102000.0,
    "originalSize": 0.1,
    "size": 0.1,
    "filledSize": 0.0,
    "vwap": 0.0,
    "isBuy": true,
    "maker": true,
    "timestamp": 1763316177219383423,
    "reason": null
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Order Update Fields:**
- `status`: Order status (see status values below)
- `symbol`: Market symbol
- `orderId`: Order ID (base58)
- `price`: Order price
- `originalSize`: Original order size
- `size`: Current remaining size
- `filledSize`: Amount filled
- `vwap`: Volume-weighted average fill price
- `isBuy`: true for buy orders
- `maker`: true if order was maker
- `timestamp`: Order timestamp (nanoseconds)
- `reason`: Rejection/cancellation reason (optional)

**Order Status Values:**

| Status | Terminal | Description |
|--------|----------|-------------|
| `placed` | No | Order placed and resting on book |
| `working` | No | Order has partial fills, still resting |
| `filled` | Yes | Order fully filled |
| `partiallyFilled` | Yes | Order partially filled and terminal |
| `cancelled` | Yes | Order cancelled by user |
| `cancelledRiskLimit` | Yes | Cancelled due to risk limit |
| `cancelledSelfCrossing` | Yes | Cancelled due to self-crossing |
| `cancelledReduceOnly` | Yes | Cancelled - would not reduce position |
| `cancelledIOC` | Yes | IOC expired without full fill |
| `rejectedCrossing` | Yes | Post-only rejected for crossing |
| `rejectedDuplicate` | Yes | Duplicate order ID |
| `rejectedRiskLimit` | Yes | Rejected due to risk limit |
| `rejectedInvalid` | Yes | Invalid order parameters |

**Example: Order Working (Partial Fill, Still Resting):**
```json
{
  "type": "account",
  "data": {
    "type": "orderUpdate",
    "status": "working",
    "symbol": "BTC-USD",
    "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
    "price": 100000.0,
    "originalSize": 0.1,
    "size": 0.05,
    "filledSize": 0.05,
    "vwap": 100000.0,
    "isBuy": true,
    "maker": true,
    "timestamp": 1763316177219383423,
    "reason": null
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Example: Order Cancelled Due to Risk Limit:**
```json
{
  "type": "account",
  "data": {
    "type": "orderUpdate",
    "status": "cancelledRiskLimit",
    "symbol": "BTC-USD",
    "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
    "price": 100000.0,
    "originalSize": 0.1,
    "size": 0.05,
    "filledSize": 0.05,
    "vwap": 100000.0,
    "isBuy": true,
    "maker": false,
    "timestamp": 1763316177219383423,
    "reason": "Position would exceed max leverage"
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Example: Order Fully Filled:**
```json
{
  "type": "account",
  "data": {
    "type": "orderUpdate",
    "status": "filled",
    "symbol": "BTC-USD",
    "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
    "price": 100000.0,
    "originalSize": 0.1,
    "size": 0.0,
    "filledSize": 0.1,
    "vwap": 100025.5,
    "isBuy": true,
    "maker": false,
    "timestamp": 1763316177219383423,
    "reason": null
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Legacy Order Messages (Deprecated):**

For backwards compatibility, `order` messages with `status: "placed"` or `status: "cancelled"` may still be emitted alongside the new `orderUpdate` messages. New integrations should use `orderUpdate` messages exclusively.

**Fill (Trade Execution):**
```json
{
  "type": "account",
  "data": {
    "type": "fill",
    "symbol": "BTC-USD",
    "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
    "price": 102000.0,
    "size": 0.05,
    "isBuy": true,
    "timestamp": 1763316177219383423,
    "maker": false
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Liquidation Event:**
```json
{
  "type": "account",
  "data": {
    "type": "liquidation",
    "symbol": "BTC-USD",
    "price": 95000.0,
    "size": 0.5,
    "isBuy": false,
    "marginPrior": 5000.0,
    "marginAfter": 0.0,
    "timestamp": 1763316177219383423
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Liquidation Fields:**
- `symbol`: Market symbol
- `price`: Liquidation price
- `size`: Position size that was liquidated
- `isBuy`: Direction of the liquidation fill
- `marginPrior`: Margin balance before liquidation
- `marginAfter`: Margin balance after liquidation
- `timestamp`: Timestamp (nanoseconds)

**ADL (Auto-Deleveraging) Event:**
```json
{
  "type": "account",
  "data": {
    "type": "ADL",
    "symbol": "BTC-USD",
    "price": 95000.0,
    "size": 0.5,
    "isBuy": false,
    "timestamp": 1763316177219383423
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**ADL Fields:**
- `symbol`: Market symbol
- `price`: ADL price
- `size`: Position size that was auto-deleveraged
- `isBuy`: Direction of the ADL fill
- `timestamp`: Timestamp (nanoseconds)

**Cancel Rejected:**
```json
{
  "type": "account",
  "data": {
    "type": "cancelOneRejected",
    "symbol": "BTC-USD",
    "orderId": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F",
    "reason": "Order not found",
    "timestamp": 1763316177219383423
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Cancel All Rejected:**
```json
{
  "type": "account",
  "data": {
    "type": "cancelAllRejected",
    "symbol": "BTC-USD",
    "reason": "No open orders",
    "timestamp": 1763316177219383423
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Leverage Update:**
```json
{
  "type": "account",
  "data": {
    "type": "leverageUpdate",
    "leverage": [
      {
        "symbol": "BTC-USD",
        "leverage": 5.0
      }
    ]
  },
  "topic": "account.9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt"
}
```

**Update Frequency:**
- **Initial Snapshot**: Sent immediately on subscription (single unified `accountSnapshot` message)
- **Event-driven Updates**: Margin, positions, and leverage settings are sent when they change
- **Real-time Events**: Immediately on ALL order state changes (`orderUpdate`), including:
  - Order placement (placed, resting)
  - Partial fills (working)
  - Full fills (filled)
  - Cancellations (cancelled, cancelledRiskLimit, cancelledIOC, etc.)
  - Rejections (rejectedCrossing, rejectedRiskLimit, etc.)

---

## Multiple Subscriptions

You can subscribe to multiple topics in a single request:

```json
{
  "method": "subscribe",
  "subscription": [
    {
      "type": "ticker",
      "symbol": "BTC-USD"
    },
    {
      "type": "l2Delta",
      "symbol": "BTC-USD"
    },
    {
      "type": "candle",
      "symbol": "BTC-USD",
      "interval": "1m"
    },
    {
      "type": "trades",
      "symbol": "BTC-USD"
    },
    {
      "type": "risk",
      "symbol": "BTC-USD"
    },
    {
      "type": "account",
      "user": "YOUR_PUBKEY"
    },
    {
      "type": "account",
      "user": ["PUBKEY1", "PUBKEY2", "PUBKEY3"]
    }
  ]
}
```

**Response:**
```json
{
  "type": "subscriptionResponse",
  "topics": [
    "ticker.BTC-USD",
    "l2delta.BTC-USD",
    "candle.BTC-USD.1m",
    "trades.BTC-USD",
    "risk.BTC-USD",
    "account.YOUR_PUBKEY",
    "account.PUBKEY1",
    "account.PUBKEY2",
    "account.PUBKEY3"
  ]
}
```

Save these topic strings to unsubscribe later using the `unsubscribe` method with the topic string.

---

## Response Fields

### Level Object
```json
{
  "px": 102777.0,    // Price
  "sz": 1.5,         // Total size at this price
  "n": 3             // Number of orders at this price
}
```

### Update Types
- `"snapshot"`: Full order book state
- `"delta"`: Incremental update to a single price level

### Levels Array
```json
"levels": [
  [<bid_levels>],    // Index 0: Bids (highest to lowest)
  [<ask_levels>]     // Index 1: Asks (lowest to highest)
]
```

### Candle Fields
- `t`: Open timestamp (milliseconds)
- `ct`: Close timestamp (milliseconds)
- `o`: Open price
- `h`: High price
- `l`: Low price
- `c`: Close price
- `v`: Volume
- `n`: Number of trades

---

## Available Subscriptions Summary

| Type | Description | Required Params | Optional Params | Update Frequency |
|------|-------------|-----------------|-----------------|------------------|
| `ticker` | Market statistics | symbol | - | Every 200ms |
| `l2Delta` | Real-time price level changes | symbol | - | Real-time |
| `l2Snapshot` | Full book snapshots | symbol | nlevels, aggregation | Every 200ms (params applied per subscription) |
| `trades` | Trade executions (fills) | symbol | - | Real-time (< 1ms) |
| `candle` | OHLCV candlestick data | symbol, interval (10s, 1m, 3m, 5m, 15m, 30m, 1h, 2h, 4h, 6h, 8h, 12h, 1d, 3d, 1w, 1M) | - | Real-time (10s instant, aggregated ~10-20s) |
| `risk` | Coin-based risk metrics | symbol | - | Event-driven (when risk changes) |
| `frontendContext` | Aggregated market context (all symbols) | - | - | Every 2 seconds |
| `account` | Portfolio, orderUpdates, margin, risk metrics | user (pubkey or array of pubkeys) | - | Initial snapshot + event-driven + real-time `orderUpdate` events |

## WebSocket Keepalive (Ping/Pong)

The server uses an explicit ping/pong liveness check implemented in `bulk-api/websocket/src/handler/connection_handler.rs`.

- Ping interval: server sends a WebSocket `ping` frame every **30 seconds**
- Pong requirement: client must reply with a WebSocket `pong` frame
- Timeout behavior: if a pong is still missing in 10 seconds, the server disconnects the connection
- Auto-pong: disabled on server (`ws.set_auto_pong(false)`), so liveness is managed explicitly

**Client recommendation:**
- Always respond immediately to ping frames with pong
- Do not treat ping/pong as application messages; they are transport-level frames
- If disconnected due to missed pong, reconnect and resubscribe to required topics

## Order Posting

### Post Request Format

All order operations use the `post` method with the new unified Transaction model:

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [Action, ...],
      "nonce": 1704067200000,
      "account": "base58_pubkey",
      "signer": "base58_pubkey",
      "signature": "base58_signature"
    }
  },
  "id": 1
}
```

**Transaction Fields:**
- `actions`: Array of actions to execute atomically (see Action Types below)
- `nonce`: Unique integer (u64) for replay protection (use timestamp in nanoseconds or incrementing counter)
- `account`: Account public key (base58) - whose account is being traded
- `signer`: Signer public key (base58) - who is signing (usually same as account, or authorized agent)
- `signature`: Ed25519 signature (base58)

**Signing**: See the HTTP API documentation (`http-readme.md`) for complete wincode serialization and signing implementation.

### Action Types

Each action in the `actions` array is a tagged object. The key is the compact action tag, the value contains the action fields.

| Action | Description | Example |
|--------|-------------|---------|
| `l` | Place a resting limit order | `{"l": {"c": "BTC-USD", "b": true, "px": 100000.0, "sz": 0.1, "tif": "GTC", "r": false}}` |
| `m` | Execute at market price | `{"m": {"c": "BTC-USD", "b": true, "sz": 0.1, "r": false}}` |
| `cx` | Cancel specific order | `{"cx": {"c": "BTC-USD", "oid": "base58_hash"}}` |
| `cxa` | Cancel all orders | `{"cxa": {"c": ["BTC-USD"]}}` or `{"cxa": {"c": []}}` |
| `faucet` | Request testnet funds | `{"faucet": {"u": "base58_pubkey", "amount": 10000.0}}` |
| `agentWalletCreation` | Register/remove agent | `{"agentWalletCreation": {"a": "base58_pubkey", "d": false}}` |
| `mod` | Modify an existing order size | `{"mod": {"oid": "base58_hash", "symbol": "BTC-USD", "amount": 0.05}}` |
| `updateUserSettings` | Update leverage settings | `{"updateUserSettings": {"m": [["BTC-USD", 5.0]]}}` |
| `whitelistFaucet` | Whitelist account for faucet (admin) | `{"whitelistFaucet": {"target": "base58_pubkey", "whitelist": true}}` |
| `px` | Submit price action (admin) | `{"px": {"t": 1704067200000000000, "c": "BTC-USD", "px": 102500.0}}` |
| `o` | Batch Pyth oracle prices (admin) | `{"o": {"oracles": [{"t": ..., "fi": 1, "px": ..., "e": -8}]}}` |

---

### 1. Place Limit Order

**Request:**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"l": {"c": "BTC-USD", "b": true, "px": 100000.0, "sz": 0.1, "tif": "GTC", "r": false}}
      ],
      "nonce": 1704067200000,
      "account": "9J8T...base58...",
      "signer": "9J8T...base58...",
      "signature": "5j7s...base58..."
    }
  },
  "id": 1
}
```

**LimitOrder Fields:**
- `c`: Symbol (e.g., "BTC-USD")
- `b`: true = buy, false = sell
- `px`: Limit price
- `sz`: Size / quantity
- `tif`: Time in force: "GTC", "IOC", or "ALO"
- `r`: Reduce only

**Time In Force:**
- `GTC` - Good Till Cancel (rests on book)
- `IOC` - Immediate or Cancel (no resting)
- `ALO` - Add Liquidity Only (post-only, maker; rejects if would cross)

**Response (Order Placed and Resting):**
```json
{
  "type": "post",
  "id": 1,
  "data": {
    "type": "action",
    "payload": {
      "status": "ok",
      "response": {
        "type": "order",
        "data": {
          "statuses": [
            {"resting": {"oid": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F"}}
          ]
        }
      }
    }
  }
}
```

**Response (Order Filled Immediately):**
```json
{
  "type": "post",
  "id": 1,
  "data": {
    "type": "action",
    "payload": {
      "status": "ok",
      "response": {
        "type": "order",
        "data": {
          "statuses": [
            {"filled": {"oid": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F", "totalSz": 0.1, "avgPx": 102500.0}}
          ]
        }
      }
    }
  }
}
```

**Response (Order Error):**
```json
{
  "type": "post",
  "id": 1,
  "data": {
    "type": "action",
    "payload": {
      "status": "ok",
      "response": {
        "type": "order",
        "data": {
          "statuses": [
            {"error": {"message": "Insufficient margin"}}
          ]
        }
      }
    }
  }
}
```

**Status Types:**

| Status | Terminal | Description | Fields |
|--------|----------|-------------|--------|
| `resting` | No | Order placed on book | `{oid}` |
| `working` | No | Partial fills, still resting | `{oid, filledSz, remainingSz, vwap}` |
| `filled` | Yes | Fully filled | `{oid, totalSz, avgPx}` |
| `partiallyFilled` | Yes | Partially filled, terminal | `{oid, totalSz, avgPx}` |
| `cancelled` | Yes | Cancelled by user | `{oid}` |
| `cancelledRiskLimit` | Yes | Cancelled due to risk limit | `{oid, reason?}` |
| `cancelledSelfCrossing` | Yes | Self-crossing | `{oid}` |
| `cancelledReduceOnly` | Yes | Would not reduce position | `{oid}` |
| `cancelledIOC` | Yes | IOC expired | `{oid, filledSz}` |
| `rejectedCrossing` | Yes | Post-only rejected | `{oid}` |
| `rejectedDuplicate` | Yes | Duplicate order ID | `{oid}` |
| `rejectedRiskLimit` | Yes | Risk limit on submission | `{oid, reason?}` |
| `rejectedInvalid` | Yes | Invalid parameters | `{oid, reason?}` |
| `deposit` | Yes | Faucet deposit succeeded | `{amount}` |
| `agentWallet` | Yes | Agent wallet registered | `{agentWallet}` |
| `error` | Yes | Generic error | `{message}` |

---

### 2. Place Market Order

**Request:**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"m": {"c": "BTC-USD", "b": true, "sz": 0.1, "r": false}}
      ],
      "nonce": 1704067200000,
      "account": "9J8T...base58...",
      "signer": "9J8T...base58...",
      "signature": "5j7s...base58..."
    }
  },
  "id": 2
}
```

---

### 2a. Modify Order

**Request:**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"mod": {"oid": "Fpa3oVuL3UzjNANAMZZdmrn6D1Zhk83GmBuJpuAWG51F", "symbol": "BTC-USD", "amount": 0.05}}
      ],
      "nonce": 1704067200000,
      "account": "9J8T...base58...",
      "signer": "9J8T...base58...",
      "signature": "5j7s...base58..."
    }
  },
  "id": 2
}
```

**ModifyOrder Fields:**
- `oid`: Order ID to modify (base58 hash)
- `symbol`: Market symbol
- `amount`: New order size

---

### 3. Batch Actions

Multiple actions can be combined in a single transaction:

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"cx": {"c": "BTC-USD", "oid": "old_order_hash_base58"}},
        {"l": {"c": "BTC-USD", "b": true, "px": 100000.0, "sz": 0.05, "tif": "GTC", "r": false}},
        {"l": {"c": "BTC-USD", "b": false, "px": 105000.0, "sz": 0.05, "tif": "GTC", "r": false}}
      ],
      "nonce": 1704067200000,
      "account": "...",
      "signer": "...",
      "signature": "..."
    }
  },
  "id": 3
}
```

---

### 4. Cancel Order

**Request:**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"cx": {"c": "BTC-USD", "oid": "order_id_hash_base58"}}
      ],
      "nonce": 1704067200000,
      "account": "9J8T...base58...",
      "signer": "9J8T...base58...",
      "signature": "5j7s...base58..."
    }
  },
  "id": 4
}
```

### 4a. Cancel All Orders

**Cancel all in a symbol:**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"cxa": {"c": ["BTC-USD"]}}
      ],
      "nonce": 1704067200000,
      "account": "...",
      "signer": "...",
      "signature": "..."
    }
  },
  "id": 5
}
```

**Cancel all across all symbols:**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"cxa": {"c": []}}
      ],
      "nonce": 1704067200001,
      "account": "...",
      "signer": "...",
      "signature": "..."
    }
  },
  "id": 6
}
```

---

### 5. Request Faucet

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"faucet": {"u": "base58_pubkey", "amount": 10000.0}}
      ],
      "nonce": 1704067200000,
      "account": "...",
      "signer": "...",
      "signature": "..."
    }
  },
  "id": 7
}
```

---

### 6. Update Leverage Settings

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"updateUserSettings": {"m": [["BTC-USD", 5.0], ["ETH-USD", 3.0]]}}
      ],
      "nonce": 1704067200000,
      "account": "...",
      "signer": "...",
      "signature": "..."
    }
  },
  "id": 8
}
```

---

### 7. Register Agent Wallet

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"agentWalletCreation": {"a": "agent_pubkey_base58", "d": false}}
      ],
      "nonce": 1704067200000,
      "account": "...",
      "signer": "...",
      "signature": "..."
    }
  },
  "id": 9
}
```

---

### 8. Whitelist Faucet (Admin)

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"whitelistFaucet": {"target": "9J8TUdEWrrcADK913r1Cs7DdqX63VdVU88imfDzT1ypt", "whitelist": true}}
      ],
      "nonce": 1704067200000,
      "account": "ADMIN_PUBKEY",
      "signer": "ADMIN_PUBKEY",
      "signature": "..."
    }
  },
  "id": 10
}
```

---

### 9. Price Update (Admin)

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"px": {"t": 1704067200000000000, "c": "BTC-USD", "px": 102500.0}}
      ],
      "nonce": 1704067200000,
      "account": "ORACLE_PUBKEY",
      "signer": "ORACLE_PUBKEY",
      "signature": "..."
    }
  },
  "id": 11
}
```

---

### 10. Pyth Oracle Batch Update (Admin)

```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"o": {"oracles": [
          {"t": 1704067200000000000, "fi": 0, "px": 10250000000000, "e": -8},
          {"t": 1704067200000000000, "fi": 1, "px": 325000000000, "e": -8},
          {"t": 1704067200000000000, "fi": 2, "px": 18500000000, "e": -8}
        ]}}
      ],
      "nonce": 1704067200000,
      "account": "ORACLE_PUBKEY",
      "signer": "ORACLE_PUBKEY",
      "signature": "..."
    }
  },
  "id": 12
}
```

**PythPrice Fields:**
- `t`: Timestamp (nanoseconds)
- `fi`: Pyth feed ID (u64)
- `px`: Price as raw integer (u64) - apply exponent to get real price
- `e`: Exponent (i16, e.g., -8 means multiply `px` by 10^-8)

---

### 11. Batch Multi-Action Transaction

Multiple actions of different types can be combined into a single atomic transaction:

**Cancel + Replace (cancel old order, place two new ones):**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"cx": {"c": "BTC-USD", "oid": "old_order_hash_base58"}},
        {"l": {"c": "BTC-USD", "b": true, "px": 99500.0, "sz": 0.05, "tif": "GTC", "r": false}},
        {"l": {"c": "BTC-USD", "b": false, "px": 105000.0, "sz": 0.05, "tif": "GTC", "r": false}}
      ],
      "nonce": 1704067200000,
      "account": "9J8T...base58...",
      "signer": "9J8T...base58...",
      "signature": "5j7s...base58..."
    }
  },
  "id": 13
}
```

**Faucet + Set Leverage + Place Order (full onboarding in one txn):**
```json
{
  "method": "post",
  "request": {
    "type": "action",
    "payload": {
      "actions": [
        {"faucet": {"u": "9J8T...base58...", "amount": 100000.0}},
        {"updateUserSettings": {"m": [["BTC-USD", 10.0], ["ETH-USD", 5.0]]}},
        {"l": {"c": "BTC-USD", "b": true, "px": 100000.0, "sz": 0.1, "tif": "GTC", "r": false}}
      ],
      "nonce": 1704067200000,
      "account": "9J8T...base58...",
      "signer": "9J8T...base58...",
      "signature": "5j7s...base58..."
    }
  },
  "id": 14
}
```

All actions in a batch share the same `nonce`, `account`, `signer`, and `signature`. The signature covers all actions together. One status per execution event is returned in the response.

---
