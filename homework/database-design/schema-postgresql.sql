CREATE TABLE customer (
    customer_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL CHECK (btrim(name) <> ''),
    phone varchar(32) NOT NULL CHECK (btrim(phone) <> '')
);

CREATE TABLE time_slot (
    slot_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    starts_at timestamptz NOT NULL UNIQUE,
    ends_at timestamptz NOT NULL,
    CHECK (ends_at > starts_at),
    EXCLUDE USING gist (tstzrange(starts_at, ends_at, '[)') WITH &&)
);

CREATE TABLE service_bay (
    bay_no smallint PRIMARY KEY CHECK (bay_no BETWEEN 1 AND 4)
);

INSERT INTO service_bay (bay_no) VALUES (1), (2), (3), (4);

CREATE TABLE slot_place (
    slot_id bigint REFERENCES time_slot ON UPDATE RESTRICT ON DELETE RESTRICT,
    bay_no smallint REFERENCES service_bay ON UPDATE RESTRICT ON DELETE RESTRICT,
    PRIMARY KEY (slot_id, bay_no)
);

CREATE TABLE service (
    service_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    name text NOT NULL UNIQUE CHECK (btrim(name) <> ''),
    tariff_kopecks integer NOT NULL CHECK (tariff_kopecks >= 0)
);

CREATE TABLE request (
    request_id varchar(64) PRIMARY KEY CHECK (btrim(request_id) <> ''),
    customer_id bigint NOT NULL REFERENCES customer ON UPDATE RESTRICT ON DELETE RESTRICT,
    slot_id bigint NOT NULL REFERENCES time_slot ON UPDATE RESTRICT ON DELETE RESTRICT,
    created_at timestamptz NOT NULL DEFAULT current_timestamp,
    status varchar(12) NOT NULL DEFAULT 'new'
        CHECK (status IN ('new', 'confirmed', 'reminded', 'visited', 'no_show', 'cancelled')),
    UNIQUE (request_id, slot_id)
);

CREATE TABLE request_service (
    request_id varchar(64) REFERENCES request ON UPDATE RESTRICT ON DELETE RESTRICT,
    service_id bigint REFERENCES service ON UPDATE RESTRICT ON DELETE RESTRICT,
    quoted_kopecks integer NOT NULL CHECK (quoted_kopecks >= 0),
    PRIMARY KEY (request_id, service_id)
);

CREATE TABLE booking (
    request_id varchar(64) PRIMARY KEY,
    slot_id bigint NOT NULL,
    bay_no smallint NOT NULL,
    UNIQUE (slot_id, bay_no),
    FOREIGN KEY (request_id, slot_id)
        REFERENCES request (request_id, slot_id) ON UPDATE RESTRICT ON DELETE RESTRICT,
    FOREIGN KEY (slot_id, bay_no)
        REFERENCES slot_place (slot_id, bay_no) ON UPDATE RESTRICT ON DELETE RESTRICT
);

CREATE TABLE status_change (
    change_id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    request_id varchar(64) NOT NULL REFERENCES request ON UPDATE RESTRICT ON DELETE RESTRICT,
    status varchar(12) NOT NULL
        CHECK (status IN ('new', 'confirmed', 'reminded', 'visited', 'no_show', 'cancelled')),
    changed_at timestamptz NOT NULL DEFAULT current_timestamp
);

CREATE INDEX request_slot_status ON request (slot_id, status);
CREATE INDEX status_change_history ON status_change (request_id, changed_at, change_id);
