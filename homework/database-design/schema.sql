PRAGMA foreign_keys = ON;
CREATE TABLE customer (
    customer_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL,
    phone TEXT NOT NULL
);
CREATE TABLE time_slot (
    slot_id INTEGER PRIMARY KEY,
    starts_at TEXT NOT NULL UNIQUE,
    ends_at TEXT NOT NULL CHECK (ends_at > starts_at)
);
CREATE TABLE request (
    request_id TEXT PRIMARY KEY,
    customer_id INTEGER NOT NULL REFERENCES customer,
    slot_id INTEGER NOT NULL REFERENCES time_slot,
    created_at TEXT NOT NULL,
    status TEXT NOT NULL DEFAULT 'new'
        CHECK (status IN ('new','confirmed','reminded','visited','no_show','cancelled')),
    UNIQUE (request_id, slot_id)
);
CREATE INDEX request_slot_status ON request (slot_id, status);
CREATE TABLE service (
    service_id INTEGER PRIMARY KEY,
    name TEXT NOT NULL UNIQUE,
    tariff_kopecks INTEGER NOT NULL CHECK (tariff_kopecks >= 0)
);
CREATE TABLE request_service (
    request_id TEXT NOT NULL REFERENCES request,
    service_id INTEGER NOT NULL REFERENCES service,
    quoted_kopecks INTEGER NOT NULL CHECK (quoted_kopecks >= 0),
    PRIMARY KEY (request_id, service_id)
);
CREATE TABLE service_bay (
    bay_no INTEGER PRIMARY KEY CHECK (bay_no BETWEEN 1 AND 4)
);
INSERT INTO service_bay VALUES (1), (2), (3), (4);
CREATE TABLE slot_place (
    slot_id INTEGER NOT NULL REFERENCES time_slot,
    bay_no INTEGER NOT NULL REFERENCES service_bay,
    PRIMARY KEY (slot_id, bay_no)
);
CREATE TABLE booking (
    request_id TEXT PRIMARY KEY,
    slot_id INTEGER NOT NULL,
    bay_no INTEGER NOT NULL,
    UNIQUE (slot_id, bay_no),
    FOREIGN KEY (request_id, slot_id) REFERENCES request (request_id, slot_id),
    FOREIGN KEY (slot_id, bay_no) REFERENCES slot_place (slot_id, bay_no)
);
CREATE TABLE status_change (
    change_id INTEGER PRIMARY KEY,
    request_id TEXT NOT NULL REFERENCES request,
    status TEXT NOT NULL CHECK (status IN ('new','confirmed','reminded','visited','no_show','cancelled')),
    changed_at TEXT NOT NULL
);
CREATE INDEX status_history ON status_change (request_id, changed_at);
