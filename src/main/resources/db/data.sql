-- Sample data: departures from Berlin Hbf

INSERT INTO stations (id, code, name) VALUES
    (1, 'BLS', 'Berlin Hbf'),
    (2, 'AH',  'Hamburg Hbf'),
    (3, 'MH',  'München Hbf'),
    (4, 'FF',  'Frankfurt (Main) Hbf'),
    (5, 'LL',  'Leipzig Hbf'),
    (6, 'DH',  'Dresden Hbf'),
    (7, 'BPD', 'Potsdam Hbf'),
    (8, 'KK',  'Köln Hbf'),
    (9, 'WR',  'Rostock Hbf');

INSERT INTO trains (train_number, category, operator_name) VALUES
    ('ICE 1007', 'ICE', 'DB Fernverkehr'),
    ('ICE 597',  'ICE', 'DB Fernverkehr'),
    ('ICE 1511', 'ICE', 'DB Fernverkehr'),
    ('IC 2241',  'IC',  'DB Fernverkehr'),
    ('ICE 849',  'ICE', 'DB Fernverkehr'),
    ('EC 175',   'IC',  'DB Fernverkehr'),
    ('RE 1',     'RE',  'ODEG'),
    ('RE 5',     'RE',  'DB Regio Nordost'),
    ('RB 23',    'RB',  'DB Regio Nordost'),
    ('S 7',      'S',   'S-Bahn Berlin');

INSERT INTO departures (train_number, origin_station_id, destination_station_id, platform, scheduled_time, delay_minutes, status) VALUES
    ('ICE 1007', 1, 3, 1, '08:04:00',  0, 'DEPARTED'),
    ('ICE 597',  1, 3, 2, '08:28:00', 12, 'DELAYED'),
    ('ICE 1511', 1, 4, 3, '08:34:00',  0, 'ON_TIME'),
    ('IC 2241',  1, 8, 4, '08:41:00',  5, 'DELAYED'),
    ('RE 1',     1, 7, 11,'08:45:00',  0, 'ON_TIME'),
    ('ICE 849',  1, 2, 6, '08:52:00',  2, 'ON_TIME'),
    ('EC 175',   1, 6, 1, '09:00:00',  0, 'CANCELLED'),
    ('RE 5',     1, 9, 12,'09:06:00', 25, 'DELAYED'),
    ('RB 23',    1, 7, 11,'09:15:00',  0, 'ON_TIME'),
    ('S 7',      1, 7, 15,'09:20:00',  1, 'ON_TIME'),
    ('ICE 1007', 1, 5, 2, '10:04:00',  0, 'ON_TIME'),
    ('ICE 597',  1, 6, 3, '10:28:00',  8, 'DELAYED');

-- Track segments between Berlin Hbf and Berlin Südkreuz.
-- Two pairs overlap on purpose so the conflict detector has something to find.
INSERT INTO track_occupations (track_id, train_number, occupied_from, occupied_to) VALUES
    ('T1', 'ICE 1007', '08:04:00', '08:11:00'),
    ('T1', 'ICE 597',  '08:40:00', '08:47:00'),
    ('T1', 'IC 2241',  '08:46:00', '08:52:00'),   -- overlaps ICE 597 (it is 12 min late)
    ('T2', 'ICE 1511', '08:34:00', '08:41:00'),
    ('T2', 'ICE 849',  '08:54:00', '09:01:00'),
    ('T3', 'RE 1',     '08:45:00', '08:55:00'),
    ('T3', 'RB 23',    '08:50:00', '08:58:00'),   -- overlaps RE 1
    ('T3', 'S 7',      '09:21:00', '09:27:00');
