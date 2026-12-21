-- RailOps schema (H2, compatible with standard SQL)

CREATE TABLE IF NOT EXISTS stations (
    id    INT          PRIMARY KEY,
    code  VARCHAR(10)  NOT NULL UNIQUE,
    name  VARCHAR(100) NOT NULL
);

CREATE TABLE IF NOT EXISTS trains (
    train_number VARCHAR(10) PRIMARY KEY,
    category     VARCHAR(5)  NOT NULL,          -- ICE, IC, RE, RB, S
    operator_name VARCHAR(50) NOT NULL
);

CREATE TABLE IF NOT EXISTS departures (
    id                     INT AUTO_INCREMENT PRIMARY KEY,
    train_number           VARCHAR(10) NOT NULL REFERENCES trains(train_number),
    origin_station_id      INT         NOT NULL REFERENCES stations(id),
    destination_station_id INT         NOT NULL REFERENCES stations(id),
    platform               INT         NOT NULL,
    scheduled_time         TIME        NOT NULL,
    delay_minutes          INT         NOT NULL DEFAULT 0,
    status                 VARCHAR(10) NOT NULL DEFAULT 'ON_TIME',
    CONSTRAINT chk_status CHECK (status IN ('ON_TIME', 'DELAYED', 'CANCELLED', 'DEPARTED')),
    CONSTRAINT chk_delay  CHECK (delay_minutes >= 0)
);

CREATE TABLE IF NOT EXISTS track_occupations (
    id            INT AUTO_INCREMENT PRIMARY KEY,
    track_id      VARCHAR(10) NOT NULL,
    train_number  VARCHAR(10) NOT NULL REFERENCES trains(train_number),
    occupied_from TIME        NOT NULL,
    occupied_to   TIME        NOT NULL,
    CONSTRAINT chk_interval CHECK (occupied_to > occupied_from)
);

CREATE INDEX IF NOT EXISTS idx_departures_time ON departures(scheduled_time);
CREATE INDEX IF NOT EXISTS idx_occupations_track ON track_occupations(track_id, occupied_from);
